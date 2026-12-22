import 'package:supabase_flutter/supabase_flutter.dart';

/// Cliente de Supabase disponible en toda la app.
SupabaseClient get db => Supabase.instance.client;
