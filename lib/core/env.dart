/// Configuração do backend (Supabase).
///
/// A anon key é pública por design — a segurança dos dados é garantida
/// pelas políticas RLS no banco (ver supabase/schema.sql).
class Env {
  static const String supabaseUrl = 'https://pnovncbsvmlpmmbfuyce.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBub3ZuY2Jzdm1scG1tYmZ1eWNlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODY1NDkyMDMsImV4cCI6MjEwMjEyNTIwM30.0zIBEnllX0W1ZqSIs0pC51ae8AHDZahktjc5RILPJ1o';
}
