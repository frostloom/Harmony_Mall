/** Device-local preferences. Choosing interests changes ranking, never catalogue membership. */
export class ExperienceSettings {
  version: number = 1;
  completed: boolean = false;
  step: number = 0;
  careMode: boolean = false;
  personalized: boolean = true;
  showWelcomeOnLaunch: boolean = false;
  showLaunchPromotion: boolean = true;
  interests: number[] = [];
}

export function normalizeExperience(value: ExperienceSettings): ExperienceSettings {
  const result = new ExperienceSettings();
  if (!value || typeof value !== 'object') return result;
  result.completed = value.completed === true;
  result.careMode = value.careMode === true;
  result.personalized = value.personalized !== false;
  result.showWelcomeOnLaunch = value.showWelcomeOnLaunch === true;
  result.showLaunchPromotion = value.showLaunchPromotion !== false;
  result.step = Number.isInteger(value.step) ? Math.max(0, Math.min(3, value.step)) : 0;
  if (Array.isArray(value.interests)) {
    value.interests.forEach((id: number) => {
      if (Number.isInteger(id) && id >= 1 && id <= 9 && !result.interests.includes(id)) result.interests.push(id);
    });
  }
  return result;
}

export function parseExperience(raw: string): ExperienceSettings {
  try { return normalizeExperience(JSON.parse(raw) as ExperienceSettings); }
  catch (_) { return new ExperienceSettings(); }
}

export function initialExperiencePage(settings: ExperienceSettings, loggedIn: boolean): string {
  if (!settings.completed || settings.showWelcomeOnLaunch) return 'pages/OnboardingPage';
  return loggedIn ? 'pages/MainPage' : 'pages/LoginPage';
}

export function initialExperienceStep(settings: ExperienceSettings, reviewing: boolean): number {
  return reviewing || settings.completed ? 0 : settings.step;
}

export function initialLaunchPage(settings: ExperienceSettings, loggedIn: boolean): string {
  return settings.showLaunchPromotion ? 'pages/SplashPage' : initialExperiencePage(settings, loggedIn);
}
