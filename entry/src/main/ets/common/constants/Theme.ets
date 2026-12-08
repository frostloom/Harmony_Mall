/** Shared visual tokens from the approved orange-market handoff. */
export class Theme {
  static readonly background: string = '#FAFAF8';
  static readonly white: string = '#FFFFFF';
  static readonly text: string = '#292622';
  static readonly muted: string = '#706B63';
  static readonly subtle: string = '#8B847A';
  static readonly accent: string = '#CF461C';
  static readonly accentSoft: string = '#FFF1E8';
  static readonly header: string = '#FFF8F1';
  static readonly hero: string = '#FFF3E6';
  static readonly heroText: string = '#69351D';
  static readonly border: string = '#EFEBE5';
  static readonly photo: string = '#F8F5F0';
  static readonly shadow: string = '#08000000';

  static font(size: number, care: boolean): number {
    return care ? Math.max(17, Math.round(size * 1.2)) : size;
  }
}
