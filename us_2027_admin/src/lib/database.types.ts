// Generated from the Supabase schema (project us-2027), trimmed to the tables
// the studio uses. Regenerate with the Supabase MCP or CLI after schema changes.
export type Database = {
  __InternalSupabase: { PostgrestVersion: '17.1' }
  public: {
    Tables: {
      gift_admins: {
        Row: { created_at: string; user_id: string }
        Insert: { created_at?: string; user_id: string }
        Update: { created_at?: string; user_id?: string }
        Relationships: []
      }
      his_wishes: {
        Row: { created_at: string; id: string; position: number; text: string }
        Insert: { created_at?: string; id?: string; position?: number; text: string }
        Update: { created_at?: string; id?: string; position?: number; text?: string }
        Relationships: []
      }
      memories: {
        Row: {
          caption: string
          created_at: string
          hero: boolean
          id: string
          photo_path: string
          place: string
          scratch: boolean
          taken_on: string
          title: string
        }
        Insert: {
          caption?: string
          created_at?: string
          hero?: boolean
          id?: string
          photo_path: string
          place?: string
          scratch?: boolean
          taken_on: string
          title?: string
        }
        Update: {
          caption?: string
          created_at?: string
          hero?: boolean
          id?: string
          photo_path?: string
          place?: string
          scratch?: boolean
          taken_on?: string
          title?: string
        }
        Relationships: []
      }
      month_headlines: {
        Row: { headline: string; month: number }
        Insert: { headline: string; month: number }
        Update: { headline?: string; month?: number }
        Relationships: []
      }
      quiz_questions: {
        Row: {
          answer: number
          created_at: string
          id: string
          options: string[]
          position: number
          question: string
          reward_memory_id: string | null
        }
        Insert: {
          answer: number
          created_at?: string
          id?: string
          options: string[]
          position?: number
          question: string
          reward_memory_id?: string | null
        }
        Update: {
          answer?: number
          created_at?: string
          id?: string
          options?: string[]
          position?: number
          question?: string
          reward_memory_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: 'quiz_questions_reward_memory_id_fkey'
            columns: ['reward_memory_id']
            isOneToOne: false
            referencedRelation: 'memories'
            referencedColumns: ['id']
          },
        ]
      }
      settings: {
        Row: {
          content_version: string
          countdown_seconds: number
          her_name: string
          his_name: string
          id: number
          letter: string
          midnight_mode: string
          signature: string
          song_path: string | null
          unlock_date: string
          unlock_hint: string
          updated_at: string
        }
        Insert: {
          content_version?: string
          countdown_seconds?: number
          her_name?: string
          his_name?: string
          id?: number
          letter?: string
          midnight_mode?: string
          signature?: string
          song_path?: string | null
          unlock_date?: string
          unlock_hint?: string
          updated_at?: string
        }
        Update: {
          content_version?: string
          countdown_seconds?: number
          her_name?: string
          his_name?: string
          id?: number
          letter?: string
          midnight_mode?: string
          signature?: string
          song_path?: string | null
          unlock_date?: string
          unlock_hint?: string
          updated_at?: string
        }
        Relationships: []
      }
    }
    Views: { [_ in never]: never }
    Functions: { [_ in never]: never }
    Enums: { [_ in never]: never }
    CompositeTypes: { [_ in never]: never }
  }
}

type T = Database['public']['Tables']
export type Settings = T['settings']['Row']
export type Memory = T['memories']['Row']
export type QuizQuestion = T['quiz_questions']['Row']
export type Wish = T['his_wishes']['Row']
export type MonthHeadline = T['month_headlines']['Row']
