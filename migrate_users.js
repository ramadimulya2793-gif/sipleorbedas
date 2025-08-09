// migrate_users.js
const { createClient } = require('@supabase/supabase-js');

// Ganti dengan URL dan Service Role Key Supabase Anda
const SUPABASE_URL = 'https://zoflhjahrlhguairqjes.supabase.co'; // e.g., 'https://abcde.supabase.co'
const SUPABASE_SERVICE_ROLE_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InpvZmxoamFocmxoZ3VhaXJxamVzIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc1MzY0NTI4OCwiZXhwIjoyMDY5MjIxMjg4fQ.fGtpLqZMMAuv3C1HlMWA9ybnX5xXKwNF3DY5HL8wsF8'; // AMAN KAN KEY INI!

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

async function migrateUsers() {
  console.log('Starting user migration...');

  try {
    // 1. Ambil semua user dari tabel public.users Anda
    const { data: dbUsers, error: dbError } = await supabase
      .from('users') // Ganti dengan nama tabel Anda jika berbeda (e.g., 'admin')
      .select('id, name, email'); // Pastikan Anda memiliki 'id' dan 'email'

    if (dbError) {
      console.error('Error fetching users from database:', dbError);
      return;
    }

    if (!dbUsers || dbUsers.length === 0) {
      console.log('No users found in the database table.');
      return;
    }

    console.log(`Found ${dbUsers.length} users in your database table.`);

    for (const user of dbUsers) {
      const { id, name, email } = user;
      console.log(`Processing user: ${email} (ID: ${id})`);

      try {
        // 2. Coba buat user di Supabase Auth
        // Catatan: Ini akan membuat user di auth.users dengan password sementara (null)
        // dan status UNCONFIRMED.
        const { data: authUser, error: authSignUpError } = await supabase.auth.admin.createUser({
          email: email,
          // Jangan sertakan password di sini jika Anda tidak punya yang asli
          // password: 'temporary-password', // Jika Anda punya password asli/sementara
          email_confirm: true, // Akan mengirim email konfirmasi
          user_metadata: {
            // Opsional: simpan metadata tambahan di auth.users jika diperlukan
            name: name,
          }
        });

        if (authSignUpError) {
          // Tangani kasus user sudah terdaftar di Auth
          if (authSignUpError.message.includes('user already exists')) {
            console.warn(`User ${email} already exists in Supabase Auth. Skipping registration.`);
            // Jika user sudah ada di Auth, kita tetap bisa kirim email reset
            await sendPasswordResetEmail(email);
          } else {
            console.error(`Error creating user ${email} in Supabase Auth:`, authSignUpError);
          }
          continue; // Lanjut ke user berikutnya
        }

        console.log(`Successfully created user ${email} in Supabase Auth.`);

        // 3. (Opsional tapi direkomendasikan): Pastikan ID di public.users cocok dengan auth.users
        // Ini penting jika Anda tidak menggunakan ID dari auth.users saat membuat entri awal
        // di public.users. Jika 'id' di public.users Anda sudah UUID dan diharapkan
        // cocok dengan auth.users, Anda bisa update.
        if (id !== authUser.user.id) {
             console.warn(`Warning: ID mismatch for user ${email}. DB ID: ${id}, Auth ID: ${authUser.user.id}`);
             // Anda mungkin perlu memperbarui kolom 'id' di tabel public.users Anda
             // agar cocok dengan authUser.user.id jika itu adalah primary key Anda.
             // Contoh:
             // const { error: updateError } = await supabase.from('users').update({ id: authUser.user.id }).eq('email', email);
             // if (updateError) console.error(`Error updating user ID in DB for ${email}:`, updateError);
        }

        // 4. Kirim email reset password ke user
        await sendPasswordResetEmail(email);

      } catch (innerError) {
        console.error(`Unexpected error processing user ${email}:`, innerError);
      }
    }

    console.log('User migration process completed.');

  } catch (error) {
    console.error('An unhandled error occurred during migration:', error);
  }
}

async function sendPasswordResetEmail(email) {
  try {
    const { error: resetError } = await supabase.auth.admin.generateLink(
      'password_recovery',
      email,
    );

    if (resetError) {
      console.error(`Error sending password reset email to ${email}:`, resetError);
    } else {
      console.log(`Password reset email sent to ${email}.`);
    }
  } catch (err) {
    console.error(`Unexpected error generating reset link for ${email}:`, err);
  }
}

migrateUsers();