class AppConstants {
  // ============================================================
  // REPLACE THESE WITH YOUR ACTUAL SUPABASE PROJECT CREDENTIALS
  // Found in: Supabase Dashboard -> Project Settings -> API
  // ============================================================
  static const String supabaseUrl = 'https://jyoumapskekkstkuzeai.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_s2slGVKymzp1c54Hg_J80Q_oKO9eG7V';

  // Parcel status values — matches your DB constraint:
  // allowed: 'on-going', 'successfully delivered', 'cancelled'
  // Assignment is tracked by assigned_rider_id, not status
  static const String statusUnassigned = 'on-going';
  static const String statusAssigned = 'on-going';

  // User status — matches your DB
  static const String statusActive = 'online';
}
