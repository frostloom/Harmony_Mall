import { preferences } from '@kit.ArkData';
import { ExperienceSettings, normalizeExperience, parseExperience } from '../../viewmodel/ExperienceSettings';

/** Commit before publishing: a failed save must not silently change the active experience. */
export class ExperienceManager {
  private static store: preferences.Preferences | null = null;
  private static context: Context | null = null;
  private static current: ExperienceSettings = new ExperienceSettings();

  static async init(context: Context): Promise<void> {
    ExperienceManager.context = context;
    try {
      ExperienceManager.store = await preferences.getPreferences(context, 'shopping_experience');
      ExperienceManager.current = parseExperience(await ExperienceManager.store.get('settings', '{}') as string);
    } catch (_) {
      ExperienceManager.current = new ExperienceSettings();
    }
    ExperienceManager.publish();
  }

  static snapshot(): ExperienceSettings { return normalizeExperience(ExperienceManager.current); }

  static async save(settings: ExperienceSettings): Promise<boolean> {
    const next = normalizeExperience(settings);
    const previous = JSON.stringify(ExperienceManager.current);
    try {
      if (!ExperienceManager.store && ExperienceManager.context) ExperienceManager.store = await preferences.getPreferences(ExperienceManager.context, 'shopping_experience');
      if (!ExperienceManager.store) return false;
      await ExperienceManager.store.put('settings', JSON.stringify(next));
      await ExperienceManager.store.flush();
      ExperienceManager.current = next;
      ExperienceManager.publish();
      return true;
    } catch (_) {
      // Preferences also has an in-memory cache; restore it if flush failed.
      try { if (ExperienceManager.store) await ExperienceManager.store.put('settings', previous); } catch (_) {}
      return false;
    }
  }

  private static publish(): void {
    AppStorage.setOrCreate('careMode', ExperienceManager.current.careMode);
    AppStorage.setOrCreate('preferredCategories', ExperienceManager.current.interests.slice());
    AppStorage.setOrCreate('personalizedRecommendations', ExperienceManager.current.personalized);
    AppStorage.setOrCreate('experienceRevision', (AppStorage.get<number>('experienceRevision') || 0) + 1);
  }
}
