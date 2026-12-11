const express = require('express');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const { OAuth2Client } = require('google-auth-library');
const path = require('path');
const fs = require('fs');
require('dotenv').config();

const db = require('./db');

const app = express();
const PORT = process.env.PORT || 5000;
const JWT_SECRET = process.env.JWT_SECRET || 'supersecretbrainbuilderskey123';
const googleClient = new OAuth2Client();
const ALLOWED_GOOGLE_CLIENT_IDS = (process.env.GOOGLE_CLIENT_ID || '')
  .split(',')
  .map((s) => s.trim())
  .filter(Boolean);

app.use(cors());
app.use(express.json({ limit: '2000mb' }));
app.use(express.urlencoded({ limit: '2000mb', extended: true }));

const uploadsDir = path.join(__dirname, 'uploads');
if (!fs.existsSync(uploadsDir)) {
  fs.mkdirSync(uploadsDir, { recursive: true });
}
app.use('/uploads', express.static(uploadsDir));

let broadcast = (data) => {};

app.get('/', (req, res) => res.send('Brain Builders Abacus Backend is running.'));
app.get('/account-deletion', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'account-deletion.html'));
});
app.get('/privacy-policy', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'privacy-policy.html'));
});

// Helper middleware to verify JWT
const authenticateToken = (req, res, next) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];
  
  if (!token) {
    return res.status(401).json({ error: 'Access token missing' });
  }

  jwt.verify(token, JWT_SECRET, (err, user) => {
    if (err) {
      return res.status(403).json({ error: 'Invalid or expired token' });
    }
    req.user = user;
    next();
  });
};

// Helper middleware to check for admin role
const isAdmin = (req, res, next) => {
  if (req.user && req.user.role === 'admin') {
    next();
  } else {
    res.status(403).json({ error: 'Admin privileges required' });
  }
};

// ==========================================
// 1. AUTHENTICATION ENDPOINTS
// ==========================================

// Register Student or Admin
app.post('/api/auth/register', async (req, res) => {
  const { full_name, email, phone, level, password, role } = req.body;

  if (!full_name || !email || !phone || !level || !password) {
    return res.status(400).json({ error: 'All fields are required' });
  }

  try {
    // Check if user already exists
    const [existing] = await db.query('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length > 0) {
      return res.status(400).json({ error: 'Email already registered' });
    }

    // Hash the password
    const hashedPassword = await bcrypt.hash(password, 10);
    const userRole = role === 'admin' ? 'admin' : 'student';
    // Students registering via signup form default to 'pending' approval
    const userStatus = userRole === 'admin' ? 'approved' : 'pending';

    // Insert user
    const [result] = await db.query(
      'INSERT INTO users (full_name, email, phone, level, password, role, status) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [full_name, email, phone, level, hashedPassword, userRole, userStatus]
    );

    res.status(201).json({
      message: 'User registered successfully. Account is pending admin approval.',
      userId: result.insertId,
      status: userStatus
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Database error during registration' });
  }
});

// Login (Standard + Admin share same endpoint)
app.post('/api/auth/login', async (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ error: 'Email and password are required' });
  }

  try {
    // Find user
    const [users] = await db.query('SELECT * FROM users WHERE email = ?', [email]);
    if (users.length === 0) {
      return res.status(400).json({ error: 'Invalid email or password' });
    }

    const user = users[0];

    // Check password
    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      return res.status(400).json({ error: 'Invalid email or password' });
    }

    // Check student approval status
    if (user.role !== 'admin') {
      const currentStatus = user.status || 'approved';
      if (currentStatus === 'pending') {
        return res.status(403).json({ error: 'Your account registration is pending approval by the administrator.' });
      }
      if (currentStatus === 'denied') {
        return res.status(403).json({ error: 'Your account registration has been denied by the administrator.' });
      }
    }

    // Sign JWT
    const token = jwt.sign(
      { id: user.id, email: user.email, role: user.role, name: user.full_name },
      JWT_SECRET,
      { expiresIn: '7d' }
    );

    res.json({
      message: 'Login successful',
      token,
      user: {
        id: user.id,
        full_name: user.full_name,
        email: user.email,
        phone: user.phone,
        level: user.level,
        role: user.role,
        status: user.status || 'approved',
        profile_image: user.profile_image || null
      }
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Database error during login' });
  }
});

// Google OAuth Sign-In / Registration
app.post('/api/auth/google', async (req, res) => {
  const { idToken, phone, level } = req.body;

  if (!idToken) {
    return res.status(400).json({ error: 'Google ID token is required' });
  }
  if (ALLOWED_GOOGLE_CLIENT_IDS.length === 0) {
    return res.status(503).json({ error: 'Google OAuth is not configured on the server (missing GOOGLE_CLIENT_ID).' });
  }

  let payload;
  try {
    const ticket = await googleClient.verifyIdToken({
      idToken,
      audience: ALLOWED_GOOGLE_CLIENT_IDS,
    });
    payload = ticket.getPayload();
  } catch (err) {
    console.error('Google token verification failed:', err.message);
    return res.status(401).json({ error: 'Invalid or expired Google Sign-In token' });
  }

  if (!payload || !payload.email || !payload.email_verified) {
    return res.status(400).json({ error: 'Google account email is missing or not verified' });
  }

  const email = payload.email.trim().toLowerCase();
  const fullName = (payload.name || email.split('@')[0]).trim();
  const picture = payload.picture || null;

  try {
    const [users] = await db.query('SELECT * FROM users WHERE email = ?', [email]);

    if (users.length > 0) {
      const user = users[0];

      if (user.role !== 'admin') {
        const currentStatus = user.status || 'approved';
        if (currentStatus === 'pending') {
          return res.status(403).json({ error: 'Your account registration is pending approval by the administrator.' });
        }
        if (currentStatus === 'denied') {
          return res.status(403).json({ error: 'Your account registration has been denied by the administrator.' });
        }
      }

      let finalProfileImage = user.profile_image || null;
      if (!finalProfileImage && picture) {
        finalProfileImage = picture;
        await db.query('UPDATE users SET profile_image = ? WHERE id = ?', [picture, user.id]).catch(() => {});
      }

      const token = jwt.sign(
        { id: user.id, email: user.email, role: user.role, name: user.full_name },
        JWT_SECRET,
        { expiresIn: '7d' }
      );

      return res.json({
        message: 'Login successful',
        token,
        user: {
          id: user.id,
          full_name: user.full_name,
          email: user.email,
          phone: user.phone,
          level: user.level,
          role: user.role,
          status: user.status || 'approved',
          profile_image: finalProfileImage,
        },
      });
    }

    // New user via Google: require phone and student level to complete profile
    if (!phone || !phone.toString().trim() || !level || !level.toString().trim()) {
      return res.json({
        needsRegistration: true,
        googleProfile: {
          full_name: fullName,
          email,
          profile_image: picture,
        },
      });
    }

    const randomPassword = crypto.randomBytes(32).toString('hex');
    const hashedPassword = await bcrypt.hash(randomPassword, 10);
    const autoApprove = process.env.GOOGLE_AUTO_APPROVE === 'true';
    const userStatus = autoApprove ? 'approved' : 'pending';

    const [result] = await db.query(
      'INSERT INTO users (full_name, email, phone, level, password, role, status, profile_image) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [fullName, email, phone.toString().trim(), level.toString().trim(), hashedPassword, 'student', userStatus, picture]
    );

    if (!autoApprove) {
      return res.status(201).json({
        message: 'Account registered with Google. Your account is pending approval by the administrator.',
        userId: result.insertId,
        status: 'pending',
      });
    }

    const token = jwt.sign(
      { id: result.insertId, email, role: 'student', name: fullName },
      JWT_SECRET,
      { expiresIn: '7d' }
    );

    return res.status(201).json({
      message: 'Login successful',
      token,
      user: {
        id: result.insertId,
        full_name: fullName,
        email,
        phone: phone.toString().trim(),
        level: level.toString().trim(),
        role: 'student',
        status: 'approved',
        profile_image: picture,
      },
    });
  } catch (err) {
    console.error('Google OAuth error:', err);
    res.status(500).json({ error: 'Database error during Google authentication' });
  }
});

// Get profile details
app.get('/api/auth/profile', authenticateToken, async (req, res) => {
  try {
    const [users] = await db.query('SELECT id, full_name, email, phone, level, role, status, profile_image, created_at FROM users WHERE id = ?', [req.user.id]);
    if (users.length === 0) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json(users[0]);
  } catch (err) {
    res.status(500).json({ error: 'Database error' });
  }
});

// Update profile details (Name, Email, Phone, Profile Image)
app.put('/api/auth/profile', authenticateToken, async (req, res) => {
  const { full_name, email, phone, profile_image } = req.body;
  const userId = req.user.id;

  if (!full_name || !email || !phone) {
    return res.status(400).json({ error: 'Full name, email, and phone are required' });
  }

  try {
    // Check if email address is already used by another user
    const [existing] = await db.query('SELECT id FROM users WHERE email = ? AND id != ?', [email, userId]);
    if (existing.length > 0) {
      return res.status(400).json({ error: 'Email address is already in use by another account' });
    }

    try {
      await db.query(
        'UPDATE users SET full_name = ?, email = ?, phone = ?, profile_image = ? WHERE id = ?',
        [full_name, email, phone, profile_image || null, userId]
      );
    } catch (dbErr) {
      // Auto-migrate column if missing
      await db.query('ALTER TABLE users ADD COLUMN profile_image LONGTEXT DEFAULT NULL').catch(() => {});
      await db.query(
        'UPDATE users SET full_name = ?, email = ?, phone = ?, profile_image = ? WHERE id = ?',
        [full_name, email, phone, profile_image || null, userId]
      );
    }

    const [updatedUsers] = await db.query(
      'SELECT id, full_name, email, phone, level, role, status, profile_image, created_at FROM users WHERE id = ?',
      [userId]
    );
    const updatedUser = updatedUsers[0];

    res.json({
      message: 'Profile updated successfully',
      user: updatedUser
    });
  } catch (err) {
    console.error('Profile update error:', err);
    res.status(500).json({ error: 'Failed to update profile: ' + err.message });
  }
});

// Shared helper to delete a user account safely (prevents deleting the sole admin)
async function deleteUserAccountById(userId, role) {
  if (role === 'admin') {
    const [admins] = await db.query("SELECT COUNT(*) AS cnt FROM users WHERE role = 'admin'");
    if (admins[0].cnt <= 1) {
      return { status: 400, error: 'Cannot delete the only administrator account' };
    }
  }
  const [result] = await db.query('DELETE FROM users WHERE id = ?', [userId]);
  if (result.affectedRows === 0) {
    return { status: 404, error: 'Account not found' };
  }
  return { status: 200, message: 'Account and associated personal data permanently deleted.' };
}

// Authenticated self-service account deletion (called from mobile app)
app.delete('/api/auth/account', authenticateToken, async (req, res) => {
  try {
    const outcome = await deleteUserAccountById(req.user.id, req.user.role);
    if (outcome.status !== 200) {
      return res.status(outcome.status).json({ error: outcome.error });
    }
    res.json({ message: outcome.message });
  } catch (err) {
    console.error('Account deletion error:', err);
    res.status(500).json({ error: 'Database error during account deletion' });
  }
});

// Public web self-service account deletion (called from /account-deletion web page)
app.post('/api/auth/public-delete-account', async (req, res) => {
  const { email, password } = req.body;
  if (!email || !password) {
    return res.status(400).json({ error: 'Email and password are required' });
  }

  try {
    const [users] = await db.query('SELECT id, password, role FROM users WHERE email = ?', [email.trim()]);
    if (users.length === 0) {
      return res.status(404).json({ error: 'No account found with that email address' });
    }

    const user = users[0];
    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      return res.status(401).json({ error: 'Invalid email or password' });
    }

    const outcome = await deleteUserAccountById(user.id, user.role);
    if (outcome.status !== 200) {
      return res.status(outcome.status).json({ error: outcome.error });
    }
    res.json({ message: outcome.message });
  } catch (err) {
    console.error('Public account deletion error:', err);
    res.status(500).json({ error: 'Database error during account deletion' });
  }
});

// ==========================================
// 2. COURSES ENDPOINTS
// ==========================================

app.get('/api/courses', async (req, res) => {
  try {
    const [courses] = await db.query('SELECT * FROM courses ORDER BY id ASC');
    res.json(courses);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/courses', authenticateToken, isAdmin, async (req, res) => {
  const { name, description, icon_name, icon_url, icon_data } = req.body;
  if (!name || !description) {
    return res.status(400).json({ error: 'Name and description are required' });
  }
  const defaultIconName = icon_name || 'abacus';
  try {
    const [result] = await db.query(
      'INSERT INTO courses (name, description, icon_name, icon_url, icon_data) VALUES (?, ?, ?, ?, ?)',
      [name, description, defaultIconName, icon_url || null, icon_data || null]
    );
    res.status(201).json({ id: result.insertId, name, description, icon_name: defaultIconName, icon_url, icon_data });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.put('/api/courses/:id', authenticateToken, isAdmin, async (req, res) => {
  const { name, description, icon_name, icon_url, icon_data } = req.body;
  const defaultIconName = icon_name || 'abacus';
  try {
    await db.query(
      'UPDATE courses SET name = ?, description = ?, icon_name = ?, icon_url = ?, icon_data = ? WHERE id = ?',
      [name, description, defaultIconName, icon_url || null, icon_data || null, req.params.id]
    );
    res.json({ message: 'Course updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.delete('/api/courses/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    await db.query('DELETE FROM courses WHERE id = ?', [req.params.id]);
    res.json({ message: 'Course deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ==========================================
// 2b. STUDENT LEVELS ENDPOINTS
// ==========================================

app.get('/api/levels', async (req, res) => {
  try {
    const [levels] = await db.query('SELECT * FROM student_levels ORDER BY id ASC');
    res.json(levels);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/admin/levels', authenticateToken, isAdmin, async (req, res) => {
  const { name, description } = req.body;
  if (!name) {
    return res.status(400).json({ error: 'Level name is required' });
  }
  try {
    const [result] = await db.query(
      'INSERT INTO student_levels (name, description) VALUES (?, ?)',
      [name, description || '']
    );
    res.status(201).json({ id: result.insertId, name, description: description || '' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.put('/api/admin/levels/:id', authenticateToken, isAdmin, async (req, res) => {
  const { name, description } = req.body;
  try {
    await db.query(
      'UPDATE student_levels SET name = ?, description = ? WHERE id = ?',
      [name, description || '', req.params.id]
    );
    res.json({ message: 'Student level updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.delete('/api/admin/levels/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    await db.query('DELETE FROM student_levels WHERE id = ?', [req.params.id]);
    res.json({ message: 'Student level deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ==========================================
// 3. ANNOUNCEMENTS & APK UPDATE ENDPOINTS
// ==========================================

// Endpoint for Admin to upload APK update file (Supports files > 300 MB)
app.post('/api/upload-apk', authenticateToken, isAdmin, async (req, res) => {
  try {
    // If request is binary stream (for 300MB+ files)
    const contentType = req.headers['content-type'] || '';
    if (contentType.includes('application/octet-stream') || req.headers['x-filename']) {
      const rawFilename = req.headers['x-filename'] || `update_${Date.now()}.apk`;
      const safeFilename = `update_${Date.now()}_${decodeURIComponent(rawFilename).replace(/[^a-zA-Z0-9_.-]/g, '_')}`;
      const filePath = path.join(uploadsDir, safeFilename);
      
      const writeStream = fs.createWriteStream(filePath);
      req.pipe(writeStream);

      writeStream.on('finish', () => {
        const relativeUrl = `/uploads/${safeFilename}`;
        res.json({
          message: 'Large APK file uploaded successfully',
          apk_url: relativeUrl,
          filename: safeFilename
        });
      });

      writeStream.on('error', (err) => {
        console.error('File stream write error:', err);
        res.status(500).json({ error: 'Failed to write large APK stream to disk' });
      });
      return;
    }

    // Standard JSON / Base64 upload fallback
    const { filename, base64_data } = req.body;
    if (!filename || !base64_data) {
      return res.status(400).json({ error: 'Filename and base64_data are required' });
    }

    const cleanBase64 = base64_data.includes(',') ? base64_data.split(',')[1] : base64_data;
    const fileBuffer = Buffer.from(cleanBase64, 'base64');
    
    const safeFilename = `update_${Date.now()}_${filename.replace(/[^a-zA-Z0-9_.-]/g, '_')}`;
    const filePath = path.join(uploadsDir, safeFilename);

    await fs.promises.writeFile(filePath, fileBuffer);

    const relativeUrl = `/uploads/${safeFilename}`;
    res.json({
      message: 'APK file uploaded successfully',
      apk_url: relativeUrl,
      filename: safeFilename
    });
  } catch (err) {
    console.error('APK Upload Error:', err);
    res.status(500).json({ error: 'Failed to save APK file on server' });
  }
});

app.get('/api/announcements', async (req, res) => {
  try {
    const [announcements] = await db.query('SELECT * FROM announcements ORDER BY id DESC');
    res.json(announcements);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/announcements', authenticateToken, isAdmin, async (req, res) => {
  const { title, content, date_str, apk_url, version_name } = req.body;
  if (!title || !content || !date_str) {
    return res.status(400).json({ error: 'Title, content, and date are required' });
  }
  const apkUrlVal = apk_url && apk_url.trim().length > 0 ? apk_url.trim() : null;
  const versionVal = version_name && version_name.trim().length > 0 ? version_name.trim() : null;

  try {
    let result;
    try {
      const [resQuery] = await db.query(
        'INSERT INTO announcements (title, content, date_str, apk_url, version_name) VALUES (?, ?, ?, ?, ?)',
        [title, content, date_str, apkUrlVal, versionVal]
      );
      result = resQuery;
    } catch (dbErr) {
      console.log('Migrating announcements table columns...');
      await db.query("ALTER TABLE announcements ADD COLUMN apk_url VARCHAR(512) DEFAULT NULL").catch(() => {});
      await db.query("ALTER TABLE announcements ADD COLUMN version_name VARCHAR(50) DEFAULT NULL").catch(() => {});
      
      const [resQuery] = await db.query(
        'INSERT INTO announcements (title, content, date_str, apk_url, version_name) VALUES (?, ?, ?, ?, ?)',
        [title, content, date_str, apkUrlVal, versionVal]
      );
      result = resQuery;
    }

    const annData = {
      id: result.insertId,
      title,
      content,
      date_str,
      apk_url: apkUrlVal,
      version_name: versionVal,
      is_update: !!apkUrlVal
    };
    broadcast({ type: 'announcement_added', data: annData });
    res.status(201).json(annData);
  } catch (err) {
    console.error('Error saving announcement:', err.message);
    res.status(500).json({ error: err.message });
  }
});

app.put('/api/announcements/:id', authenticateToken, isAdmin, async (req, res) => {
  const { title, content, date_str, apk_url, version_name } = req.body;
  const apkUrlVal = apk_url && apk_url.trim().length > 0 ? apk_url.trim() : null;
  const versionVal = version_name && version_name.trim().length > 0 ? version_name.trim() : null;

  try {
    try {
      await db.query(
        'UPDATE announcements SET title = ?, content = ?, date_str = ?, apk_url = ?, version_name = ? WHERE id = ?',
        [title, content, date_str, apkUrlVal, versionVal, req.params.id]
      );
    } catch (dbErr) {
      await db.query("ALTER TABLE announcements ADD COLUMN apk_url VARCHAR(512) DEFAULT NULL").catch(() => {});
      await db.query("ALTER TABLE announcements ADD COLUMN version_name VARCHAR(50) DEFAULT NULL").catch(() => {});
      await db.query(
        'UPDATE announcements SET title = ?, content = ?, date_str = ?, apk_url = ?, version_name = ? WHERE id = ?',
        [title, content, date_str, apkUrlVal, versionVal, req.params.id]
      );
    }

    const annData = {
      id: parseInt(req.params.id),
      title,
      content,
      date_str,
      apk_url: apkUrlVal,
      version_name: versionVal,
      is_update: !!apkUrlVal
    };
    broadcast({ type: 'announcement_updated', data: annData });
    res.json({ message: 'Announcement updated successfully', data: annData });
  } catch (err) {
    console.error('Error updating announcement:', err.message);
    res.status(500).json({ error: err.message });
  }
});

app.delete('/api/announcements/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    await db.query('DELETE FROM announcements WHERE id = ?', [req.params.id]);
    broadcast({ type: 'announcement_deleted', data: { id: parseInt(req.params.id) } });
    res.json({ message: 'Announcement deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ==========================================
// 4. QUIZZES AND QUESTIONS ENDPOINTS
// ==========================================

// Get all quizzes
app.get('/api/quizzes', async (req, res) => {
  const { course_id, type, target_level, is_active } = req.query;
  try {
    let sql = `
      SELECT q.*, c.name as course_name, COUNT(qs.id) as num_questions 
      FROM quizzes q 
      JOIN courses c ON q.course_id = c.id 
      LEFT JOIN questions qs ON qs.quiz_id = q.id
    `;
    const params = [];
    const conditions = [];

    if (course_id) {
      conditions.push('q.course_id = ?');
      params.push(course_id);
    }
    if (type) {
      conditions.push('q.type = ?');
      params.push(type);
    }
    if (target_level) {
      conditions.push('(q.target_level = ? OR q.target_level = "All Levels")');
      params.push(target_level);
    }
    if (is_active !== undefined) {
      conditions.push('q.is_active = ?');
      params.push(is_active === 'true' || is_active === '1' ? 1 : 0);
    }

    if (conditions.length > 0) {
      sql += ' WHERE ' + conditions.join(' AND ');
    }

    sql += ' GROUP BY q.id, c.name ORDER BY q.id DESC';
    
    const [quizzes] = await db.query(sql, params);
    res.json(quizzes);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get quiz questions
app.get('/api/quizzes/:id/questions', authenticateToken, async (req, res) => {
  try {
    const [questions] = await db.query(
      'SELECT id, quiz_id, question_text, option_a, option_b, option_c, option_d, correct_option FROM questions WHERE quiz_id = ? ORDER BY id ASC',
      [req.params.id]
    );
    res.json(questions);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Create Quiz
app.post('/api/quizzes', authenticateToken, isAdmin, async (req, res) => {
  const { course_id, title, description, time_limit, type, target_level, is_active } = req.body;
  if (!course_id || !title) {
    return res.status(400).json({ error: 'Course ID and title are required' });
  }
  const qType = type === 'exam' ? 'exam' : 'practice';
  const qLevel = target_level || 'All Levels';
  const qActive = is_active !== undefined ? (is_active ? 1 : 0) : 1;
  const qTime = time_limit || 120;
  const qDesc = description ? description.trim() : '';

  try {
    const [result] = await db.query(
      'INSERT INTO quizzes (course_id, title, description, time_limit, type, target_level, is_active) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [course_id, title, qDesc, qTime, qType, qLevel, qActive]
    );
    res.status(201).json({
      id: result.insertId,
      course_id,
      title,
      description: qDesc,
      time_limit: qTime,
      type: qType,
      target_level: qLevel,
      is_active: qActive
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Edit Quiz
app.put('/api/quizzes/:id', authenticateToken, isAdmin, async (req, res) => {
  const { course_id, title, description, time_limit, type, target_level, is_active } = req.body;
  if (!course_id || !title) {
    return res.status(400).json({ error: 'Course ID and title are required' });
  }
  const qType = type === 'exam' ? 'exam' : 'practice';
  const qLevel = target_level || 'All Levels';
  const qActive = is_active !== undefined ? (is_active ? 1 : 0) : 1;
  const qTime = time_limit || 120;
  const qDesc = description ? description.trim() : '';

  try {
    await db.query(
      'UPDATE quizzes SET course_id = ?, title = ?, description = ?, time_limit = ?, type = ?, target_level = ?, is_active = ? WHERE id = ?',
      [course_id, title, qDesc, qTime, qType, qLevel, qActive, req.params.id]
    );
    res.json({ message: 'Quiz details updated' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Delete Quiz
app.delete('/api/quizzes/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    await db.query('DELETE FROM quizzes WHERE id = ?', [req.params.id]);
    res.json({ message: 'Quiz deleted' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Add Question to Quiz
app.post('/api/quizzes/:id/questions', authenticateToken, isAdmin, async (req, res) => {
  const { question_text, option_a, option_b, option_c, option_d, correct_option } = req.body;
  if (!question_text || !option_a || !option_b || !option_c || !option_d || !correct_option) {
    return res.status(400).json({ error: 'All fields are required' });
  }
  try {
    const [result] = await db.query(
      'INSERT INTO questions (quiz_id, question_text, option_a, option_b, option_c, option_d, correct_option) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [req.params.id, question_text, option_a, option_b, option_c, option_d, correct_option]
    );
    res.status(201).json({
      id: result.insertId,
      quiz_id: req.params.id,
      question_text,
      option_a,
      option_b,
      option_c,
      option_d,
      correct_option
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Update Question
app.put('/api/questions/:id', authenticateToken, isAdmin, async (req, res) => {
  const { question_text, option_a, option_b, option_c, option_d, correct_option } = req.body;
  try {
    await db.query(
      'UPDATE questions SET question_text = ?, option_a = ?, option_b = ?, option_c = ?, option_d = ?, correct_option = ? WHERE id = ?',
      [question_text, option_a, option_b, option_c, option_d, correct_option, req.params.id]
    );
    res.json({ message: 'Question updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Delete Question
app.delete('/api/questions/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    await db.query('DELETE FROM questions WHERE id = ?', [req.params.id]);
    res.json({ message: 'Question deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ==========================================
// 5. GALLERY ENDPOINTS
// ==========================================

app.get('/api/gallery', async (req, res) => {
  try {
    const [items] = await db.query('SELECT id, image_url, caption, created_at FROM gallery ORDER BY id DESC');
    res.json(items);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/gallery', authenticateToken, isAdmin, async (req, res) => {
  const { image_url, caption, image_base64, mime_type } = req.body;
  if (!caption) {
    return res.status(400).json({ error: 'Caption is required' });
  }
  try {
    if (image_base64) {
      const buffer = Buffer.from(image_base64, 'base64');
      const detectedMime = mime_type || 'image/jpeg';
      
      const [result] = await db.query(
        'INSERT INTO gallery (image_url, image_data, mime_type, caption) VALUES (?, ?, ?, ?)',
        ['', buffer, detectedMime, caption]
      );
      
      const insertId = result.insertId;
      const imageUrl = `${req.protocol}://${req.get('host')}/api/gallery/image/${insertId}`;
      
      await db.query(
        'UPDATE gallery SET image_url = ? WHERE id = ?',
        [imageUrl, insertId]
      );
      
      broadcast({ type: 'gallery_added', data: { id: insertId, image_url: imageUrl, caption } });
      res.status(201).json({ id: insertId, image_url: imageUrl, caption });
    } else {
      if (!image_url) {
        return res.status(400).json({ error: 'Image URL or Image Base64 is required' });
      }
      const [result] = await db.query(
        'INSERT INTO gallery (image_url, caption) VALUES (?, ?)',
        [image_url, caption]
      );
      broadcast({ type: 'gallery_added', data: { id: result.insertId, image_url, caption } });
      res.status(201).json({ id: result.insertId, image_url, caption });
    }
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Serve image from database blob
app.get('/api/gallery/image/:id', async (req, res) => {
  try {
    const [rows] = await db.query(
      'SELECT image_data, mime_type FROM gallery WHERE id = ?',
      [req.params.id]
    );
    
    if (rows.length === 0 || !rows[0].image_data) {
      return res.status(404).json({ error: 'Image not found' });
    }
    
    const row = rows[0];
    res.setHeader('Content-Type', row.mime_type || 'image/jpeg');
    res.send(row.image_data);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.delete('/api/gallery/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    await db.query('DELETE FROM gallery WHERE id = ?', [req.params.id]);
    broadcast({ type: 'gallery_deleted', data: { id: parseInt(req.params.id) } });
    res.json({ message: 'Gallery item deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ==========================================
// 6. QUIZ ATTEMPTS (SCORES) ENDPOINTS
// ==========================================

// Submit attempt
app.post('/api/quiz-attempts', authenticateToken, async (req, res) => {
  const { quiz_id, score, total_questions } = req.body;
  if (quiz_id === undefined || score === undefined || total_questions === undefined) {
    return res.status(400).json({ error: 'All score details are required' });
  }
  try {
    // Check if quiz is an exam and enforce one-time submission rule
    const [quizRows] = await db.query('SELECT type FROM quizzes WHERE id = ?', [quiz_id]);
    if (quizRows.length > 0 && quizRows[0].type === 'exam') {
      const [existingAttempts] = await db.query(
        'SELECT id FROM quiz_attempts WHERE user_id = ? AND quiz_id = ? LIMIT 1',
        [req.user.id, quiz_id]
      );
      if (existingAttempts.length > 0) {
        return res.status(400).json({ error: 'Re-taking exams is not allowed. You have already submitted this exam.' });
      }
    }

    await db.query(
      'INSERT INTO quiz_attempts (user_id, quiz_id, score, total_questions) VALUES (?, ?, ?, ?)',
      [req.user.id, quiz_id, score, total_questions]
    );
    res.status(201).json({ message: 'Score saved successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get attempts for a user
app.get('/api/quiz-attempts/user/:userId', authenticateToken, async (req, res) => {
  try {
    // A user can view their own attempts, admins can view any
    if (req.user.role !== 'admin' && req.user.id !== parseInt(req.params.userId)) {
      return res.status(403).json({ error: 'Unauthorized score access' });
    }

    const [attempts] = await db.query(
      `SELECT qa.*, q.title as quiz_title, q.type as quiz_type, COALESCE(q.is_results_published, 0) as is_results_published, c.name as course_name 
       FROM quiz_attempts qa 
       JOIN quizzes q ON qa.quiz_id = q.id 
       JOIN courses c ON q.course_id = c.id 
       WHERE qa.user_id = ? 
       ORDER BY qa.completed_at DESC`,
      [req.params.userId]
    );
    res.json(attempts);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin toggle publish exam results
app.put('/api/admin/quizzes/:id/publish-results', authenticateToken, isAdmin, async (req, res) => {
  const { is_results_published } = req.body;
  const isPub = is_results_published === 1 || is_results_published === true ? 1 : 0;
  try {
    await db.query(
      'UPDATE quizzes SET is_results_published = ? WHERE id = ?',
      [isPub, req.params.id]
    );
    broadcast({ type: 'EXAM_RESULTS_PUBLISHED', quizId: req.params.id, isResultsPublished: isPub });
    res.json({ message: `Exam results ${isPub === 1 ? 'published' : 'unpublished'} successfully`, is_results_published: isPub });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get quizzes NOT yet completed by user (for "Unfinished Quiz" section)
app.get('/api/quizzes/incomplete/:userId', authenticateToken, async (req, res) => {
  try {
    if (req.user.role !== 'admin' && req.user.id !== parseInt(req.params.userId)) {
      return res.status(403).json({ error: 'Unauthorized' });
    }
    const { type, target_level } = req.query;
    let sql = `
      SELECT q.id, q.course_id, q.title, q.description, q.time_limit, q.type, q.target_level, q.is_active,
             COALESCE(q.is_results_published, 0) as is_results_published,
             c.name as course_name, COUNT(qs.id) as num_questions,
             best.best_score, best.total_questions as best_total
      FROM quizzes q
      JOIN courses c ON q.course_id = c.id
      LEFT JOIN questions qs ON qs.quiz_id = q.id
      LEFT JOIN (
        SELECT quiz_id, MAX(score) as best_score, total_questions
        FROM quiz_attempts
        WHERE user_id = ?
        GROUP BY quiz_id
      ) best ON best.quiz_id = q.id
      WHERE best.quiz_id IS NULL AND q.is_active = 1
    `;
    const params = [req.params.userId];
    if (type) {
      sql += ' AND q.type = ?';
      params.push(type);
    }
    if (target_level) {
      sql += ' AND (q.target_level = ? OR q.target_level = "All Levels")';
      params.push(target_level);
    }
    sql += ' GROUP BY q.id, c.name ORDER BY q.id DESC';

    const [rows] = await db.query(sql, params);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Get per-quiz stats for user (completed quizzes with best score)
app.get('/api/quizzes/stats/:userId', authenticateToken, async (req, res) => {
  try {
    if (req.user.role !== 'admin' && req.user.id !== parseInt(req.params.userId)) {
      return res.status(403).json({ error: 'Unauthorized' });
    }
    const [rows] = await db.query(
      `SELECT q.id as quiz_id, q.title, MAX(qa.score) as best_score, 
              MAX(qa.total_questions) as total_questions,
              COUNT(qa.id) as attempt_count
       FROM quiz_attempts qa
       JOIN quizzes q ON qa.quiz_id = q.id
       WHERE qa.user_id = ?
       GROUP BY qa.quiz_id, q.title`,
      [req.params.userId]
    );
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});


// ==========================================
// 6.5. LEADERBOARD ENDPOINTS
// ==========================================
app.get('/api/leaderboard', async (req, res) => {
  const { timeframe } = req.query; // 'today', 'month', 'all'
  let dateCondition = '';
  
  if (timeframe === 'today') {
    dateCondition = 'AND qa.completed_at >= CURDATE()';
  } else if (timeframe === 'month') {
    dateCondition = "AND qa.completed_at >= DATE_FORMAT(NOW(), '%Y-%m-01')";
  }

  try {
    const query = `
      SELECT u.id, u.full_name, COALESCE(SUM(qa.score), 0) as total_score 
      FROM users u 
      LEFT JOIN quiz_attempts qa ON u.id = qa.user_id ${dateCondition}
      WHERE u.role = 'student' 
      GROUP BY u.id 
      ORDER BY total_score DESC
    `;
    const [rows] = await db.query(query);
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Broadcast a test notification over WebSocket
app.post('/api/test-notification', (req, res) => {
  const { title, body } = req.body;
  broadcast({
    type: 'announcement_added',
    data: {
      title: title || 'Test Notification',
      content: body || 'This is a test notification sent by the administrator.'
    }
  });
  res.json({ message: 'Test notification broadcasted successfully' });
});

// ==========================================
// 6.8. STUDENT LEVELS ENDPOINTS
// ==========================================
app.get('/api/levels', async (req, res) => {
  try {
    const [levels] = await db.query('SELECT id, name, description, created_at FROM student_levels ORDER BY id ASC');
    res.json(levels);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/admin/levels', authenticateToken, isAdmin, async (req, res) => {
  const { name, description } = req.body;
  if (!name || name.trim().length === 0) {
    return res.status(400).json({ error: 'Level name is required' });
  }
  try {
    const [result] = await db.query(
      'INSERT INTO student_levels (name, description) VALUES (?, ?)',
      [name.trim(), description ? description.trim() : '']
    );
    broadcast({ type: 'LEVEL_ADDED', level: { id: result.insertId, name: name.trim(), description: description ? description.trim() : '' } });
    res.status(201).json({ id: result.insertId, name: name.trim(), description: description ? description.trim() : '' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.put('/api/admin/levels/:id', authenticateToken, isAdmin, async (req, res) => {
  const { name, description } = req.body;
  if (!name || name.trim().length === 0) {
    return res.status(400).json({ error: 'Level name is required' });
  }
  try {
    await db.query(
      'UPDATE student_levels SET name = ?, description = ? WHERE id = ?',
      [name.trim(), description ? description.trim() : '', req.params.id]
    );
    broadcast({ type: 'LEVEL_UPDATED', levelId: req.params.id });
    res.json({ message: 'Level updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.delete('/api/admin/levels/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    await db.query('DELETE FROM student_levels WHERE id = ?', [req.params.id]);
    broadcast({ type: 'LEVEL_DELETED', levelId: req.params.id });
    res.json({ message: 'Level deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ==========================================
// 7. ADMIN STATS & USERS ENDPOINTS
// ==========================================

// Get all users (students and admins) for User Management
app.get('/api/admin/users', authenticateToken, isAdmin, async (req, res) => {
  try {
    const [users] = await db.query(
      'SELECT id, full_name, email, phone, level, role, status, created_at FROM users ORDER BY id DESC'
    );
    res.json(users);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin create user
app.post('/api/admin/users', authenticateToken, isAdmin, async (req, res) => {
  const { full_name, email, phone, level, password, role, status } = req.body;
  if (!full_name || !email || !phone || !level || !password) {
    return res.status(400).json({ error: 'All fields are required' });
  }
  try {
    const [existing] = await db.query('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length > 0) {
      return res.status(400).json({ error: 'Email already exists' });
    }
    const hashedPassword = await bcrypt.hash(password, 10);
    const userRole = role === 'admin' ? 'admin' : 'student';
    const userStatus = status || 'approved';
    const [result] = await db.query(
      'INSERT INTO users (full_name, email, phone, level, password, role, status) VALUES (?, ?, ?, ?, ?, ?, ?)',
      [full_name, email, phone, level, hashedPassword, userRole, userStatus]
    );
    res.status(201).json({ id: result.insertId, full_name, email, phone, level, role: userRole, status: userStatus });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin edit user
app.put('/api/admin/users/:id', authenticateToken, isAdmin, async (req, res) => {
  const { full_name, email, phone, level, role, status, password } = req.body;
  try {
    const userRole = role === 'admin' ? 'admin' : 'student';
    const userStatus = status || 'approved';
    if (password && password.trim().length > 0) {
      const hashedPassword = await bcrypt.hash(password.trim(), 10);
      await db.query(
        'UPDATE users SET full_name = ?, email = ?, phone = ?, level = ?, role = ?, status = ?, password = ? WHERE id = ?',
        [full_name, email, phone, level, userRole, userStatus, hashedPassword, req.params.id]
      );
    } else {
      await db.query(
        'UPDATE users SET full_name = ?, email = ?, phone = ?, level = ?, role = ?, status = ? WHERE id = ?',
        [full_name, email, phone, level, userRole, userStatus, req.params.id]
      );
    }
    res.json({ message: 'User updated successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin Quick Approve / Deny User Status
app.put('/api/admin/users/:id/status', authenticateToken, isAdmin, async (req, res) => {
  const { status } = req.body;
  if (!['pending', 'approved', 'denied'].includes(status)) {
    return res.status(400).json({ error: 'Invalid status value' });
  }
  try {
    await db.query('UPDATE users SET status = ? WHERE id = ?', [status, req.params.id]);
    broadcast({ type: 'USER_STATUS_UPDATED', userId: req.params.id, status });
    res.json({ message: `User status successfully updated to ${status}` });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.delete('/api/admin/users/:id', authenticateToken, isAdmin, async (req, res) => {
  try {
    if (req.user.id === parseInt(req.params.id)) {
      return res.status(400).json({ error: 'Cannot delete your own admin account' });
    }
    await db.query('DELETE FROM users WHERE id = ?', [req.params.id]);
    res.json({ message: 'User deleted successfully' });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin view all practice and exam results across all students
app.get('/api/admin/quiz-results', authenticateToken, isAdmin, async (req, res) => {
  try {
    const [results] = await db.query(
      `SELECT 
        qa.id AS attempt_id,
        u.id AS user_id,
        u.full_name AS student_name,
        u.email AS student_email,
        u.level AS student_level,
        q.id AS quiz_id,
        q.title AS quiz_title,
        q.type AS quiz_type,
        c.name AS course_name,
        qa.score,
        qa.total_questions,
        ROUND((qa.score / qa.total_questions) * 100) AS percentage,
        qa.completed_at
       FROM quiz_attempts qa
       JOIN users u ON qa.user_id = u.id
       JOIN quizzes q ON qa.quiz_id = q.id
       LEFT JOIN courses c ON q.course_id = c.id
       ORDER BY qa.completed_at DESC`
    );
    res.json(results);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin overview stats
app.get('/api/admin/stats', authenticateToken, isAdmin, async (req, res) => {
  try {
    const [
      [[{ studentsCount }]],
      [[{ coursesCount }]],
      [[{ quizzesCount }]],
      [[{ galleryCount }]],
      [recentAttempts]
    ] = await Promise.all([
      db.query('SELECT COUNT(*) as studentsCount FROM users WHERE role = "student"'),
      db.query('SELECT COUNT(*) as coursesCount FROM courses'),
      db.query('SELECT COUNT(*) as quizzesCount FROM quizzes'),
      db.query('SELECT COUNT(*) as galleryCount FROM gallery'),
      db.query(
        `SELECT qa.score, qa.total_questions, qa.completed_at, u.full_name, q.title as quiz_title 
         FROM quiz_attempts qa 
         JOIN users u ON qa.user_id = u.id 
         JOIN quizzes q ON qa.quiz_id = q.id 
         ORDER BY qa.completed_at DESC LIMIT 5`
      )
    ]);

    res.json({
      counts: {
        students: studentsCount,
        courses: coursesCount,
        quizzes: quizzesCount,
        gallery: galleryCount
      },
      recentAttempts
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ==========================================
// 8. AUTO SEEDING ROUTINE
// ==========================================

async function seedData() {
  try {
    // Connect pool
    await db.initializeDatabase();
    const pool = db.getPool();
    // Ensure users table has status and profile_image columns
    try {
      await db.query("ALTER TABLE users ADD COLUMN status ENUM('pending', 'approved', 'denied') DEFAULT 'approved'");
    } catch (_) {}
    try {
      await db.query("ALTER TABLE users ADD COLUMN profile_image LONGTEXT DEFAULT NULL");
    } catch (_) {}

    // Ensure student_levels table exists
    try {
      await db.query(`
        CREATE TABLE IF NOT EXISTS student_levels (
          id INT AUTO_INCREMENT PRIMARY KEY,
          name VARCHAR(100) UNIQUE NOT NULL,
          description VARCHAR(255) DEFAULT '',
          created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
      `);
    } catch (_) {}

    // Seed default student levels if empty
    try {
      const [levels] = await db.query('SELECT id FROM student_levels LIMIT 1');
      if (levels.length === 0) {
        await db.query(`
          INSERT INTO student_levels (name, description) VALUES 
          ('Level 1 (Junior)', 'Junior fundamental abacus arithmetic'),
          ('Level 2 (Basic)', 'Basic addition and subtraction techniques'),
          ('Level 3 (Intermediate)', 'Multiplication, division, and speed calculations'),
          ('Level 4 (Advanced)', 'Advanced mental math and championship tier'),
          ('All Levels', 'Suitable for students of any level tier')
        `);
        console.log('Student levels seeded.');
      }
    } catch (_) {}

    // Ensure courses table has custom icon columns
    try {
      await db.query('ALTER TABLE courses ADD COLUMN icon_url VARCHAR(512) DEFAULT NULL');
    } catch (_) {}
    try {
      await db.query('ALTER TABLE courses ADD COLUMN icon_data LONGTEXT DEFAULT NULL');
    } catch (_) {}

    // Ensure announcements table has apk_url and version_name columns
    try {
      await db.query("ALTER TABLE announcements ADD COLUMN apk_url VARCHAR(512) DEFAULT NULL");
    } catch (_) {}
    try {
      await db.query("ALTER TABLE announcements ADD COLUMN version_name VARCHAR(50) DEFAULT NULL");
    } catch (_) {}

    // Ensure quizzes table has required columns
    try {
      await db.query('ALTER TABLE quizzes ADD COLUMN time_limit INT DEFAULT 120');
    } catch (_) {}
    try {
      await db.query("ALTER TABLE quizzes ADD COLUMN type ENUM('practice', 'exam') DEFAULT 'practice'");
    } catch (_) {}
    try {
      await db.query("ALTER TABLE quizzes ADD COLUMN target_level VARCHAR(100) DEFAULT 'All Levels'");
    } catch (_) {}
    try {
      await db.query("ALTER TABLE quizzes ADD COLUMN is_active TINYINT(1) DEFAULT 1");
    } catch (_) {}
    try {
      await db.query("ALTER TABLE quizzes ADD COLUMN is_results_published TINYINT(1) DEFAULT 0");
    } catch (_) {}

    // A. Seed default users
    const [users] = await db.query('SELECT id FROM users LIMIT 1');
    if (users.length === 0) {
      console.log('Seeding default users...');
      const adminHash = await bcrypt.hash('admin123', 10);
      const studentHash = await bcrypt.hash('student123', 10);
      
      await db.query(
        `INSERT INTO users (full_name, email, phone, level, password, role) VALUES 
        ('Admin User', 'admin@brainbuilders.com', '+919999999999', 'Master', ?, 'admin'),
        ('Arjun Sharma', 'student@brainbuilders.com', '+918888888888', 'Abacus Level 2', ?, 'student')`,
        [adminHash, studentHash]
      );
      console.log('Users seeded.');
    }

    // B. Seed default courses
    const [courses] = await db.query('SELECT id FROM courses LIMIT 1');
    if (courses.length === 0) {
      console.log('Seeding default courses...');
      await db.query(
        `INSERT INTO courses (id, name, description, icon_name) VALUES 
        (1, 'Abacus', 'Sharpen calculation speeds and mental arithmetic using traditional abacus beads.', 'abacus'),
        (2, 'Vedic Maths', 'Learn ancient speed math techniques and tricks for fast multi-digit arithmetic.', 'vedic_maths'),
        (3, 'Chess', 'Enhance strategic thinking, concentration, and foresight through the royal board game.', 'chess'),
        (4, 'Rubik\\'s Cube', 'Master pattern recognition, algorithms, and cognitive agility by solving 3x3 cubes.', 'rubiks_cube')`
      );
      console.log('Courses seeded.');
    }

    // C. Seed default announcements
    const [announcements] = await db.query('SELECT id FROM announcements LIMIT 1');
    if (announcements.length === 0) {
      console.log('Seeding default announcements...');
      await db.query(
        `INSERT INTO announcements (title, content, date_str) VALUES 
        ('Abacus Competition 2026', 'National Abacus Competition is scheduled for next month. Register on or before May 15th to participate.', '30 May 2026'),
        ('Abacus Championship Awards', 'Announcing the winners of the local level championship. Arjun secured the first rank in Level 2 calculation speed!', '25 May 2026')`
      );
      console.log('Announcements seeded.');
    }

    // D. Seed default quizzes & exams
    const [quizzes] = await db.query('SELECT id FROM quizzes LIMIT 1');
    if (quizzes.length === 0) {
      console.log('Seeding default quizzes & exams...');
      await db.query(
        `INSERT INTO quizzes (id, course_id, title, description, time_limit, type, target_level, is_active) VALUES 
        (1, 1, 'Abacus Level 2 Practice', 'Solve basic arithmetic operations using abacus methods. 10 questions.', 120, 'practice', 'Abacus Level 2', 1),
        (2, 2, 'Vedic Math Practice', 'Practice fast multiplication tricks using Vedic formulas. 10 questions.', 120, 'practice', 'All Levels', 1),
        (3, 1, 'Abacus Level Test Exam', 'Official exam test for Abacus Level 2 certification.', 180, 'exam', 'Abacus Level 2', 1),
        (4, 2, 'Speed Test Exam', 'Speed arithmetic evaluation exam for all levels.', 150, 'exam', 'All Levels', 1),
        (5, 3, 'Mock Test Exam', 'Comprehensive mock examination test.', 240, 'exam', 'Abacus Level 2', 0),
        (6, 4, 'Championship Test Exam', 'National championship qualification exam.', 300, 'exam', 'Abacus Level 2', 0)`
      );

      // Seed questions
      await db.query(
        `INSERT INTO questions (quiz_id, question_text, option_a, option_b, option_c, option_d, correct_option) VALUES 
        (1, 'What is the sum of 5 and 3 in Abacus standard bead counting?', '7', '8', '9', '6', 'B'),
        (1, 'Add beads: 2 + 2 + 5 - 3 = ?', '5', '6', '7', '4', 'B'),
        (1, 'A bead on the upper deck of an abacus represents which numerical value?', '1', '5', '10', '0', 'B'),
        (1, 'What is 10 + 25 - 15?', '10', '15', '20', '25', 'C'),
        (1, 'Calculate: 15 + 4 - 3 + 2', '18', '19', '17', '16', 'A'),
        
        (2, 'Multiply 11 x 11 using Vedic maths shortcuts:', '111', '121', '131', '141', 'B'),
        (2, 'Using the Ekadhikena Purvena method, what is the square of 25?', '525', '625', '650', '225', 'B'),
        (2, 'Solve 99 x 98 using base 100 subtraction method:', '9702', '9602', '9802', '9704', 'A'),
        
        (3, 'Abacus Exam: 45 + 55 - 20 = ?', '70', '80', '90', '100', 'B'),
        (3, 'Abacus Exam: Multiply 12 x 5 on mental abacus:', '50', '60', '70', '80', 'B'),

        (4, 'Speed Exam: What is 15 x 12?', '180', '160', '170', '190', 'A'),
        (4, 'Speed Exam: Square of 35 is?', '1225', '1215', '1235', '1245', 'A'),

        (5, 'Mock Exam Q1: Strategic move in chess notation e4 is?', 'King pawn', 'Queen pawn', 'Knight', 'Bishop', 'A'),

        (6, 'Championship Q1: What is the minimum moves to solve a 3x3 Rubik cube state?', '20', '18', '25', '30', 'A')`
      );
      console.log('Quizzes and exams seeded.');
    }

    // E. Seed default gallery
    const [gallery] = await db.query('SELECT id FROM gallery LIMIT 1');
    if (gallery.length === 0) {
      console.log('Seeding default gallery...');
      await db.query(
        `INSERT INTO gallery (image_url, caption) VALUES 
        ('https://images.unsplash.com/photo-1543002588-bfa74002ed7e?auto=format&fit=crop&q=80&w=400', 'Children practicing abacus calculations together.'),
        ('https://images.unsplash.com/photo-1497633762265-9d179a990aa6?auto=format&fit=crop&q=80&w=400', 'Our classroom learning library and study guides.')`
      );
      console.log('Gallery seeded.');
    }

  } catch (err) {
    console.error('Data seeding failed:', err.message);
  }
}

// Start Server (Configured for large 300MB+ file uploads)
const server = app.listen(PORT, async () => {
  console.log(`Backend server running on http://localhost:${PORT}`);
  await seedData();
});

// Configure 30-minute timeout for large 300MB+ file streams
server.timeout = 30 * 60 * 1000;
server.keepAliveTimeout = 30 * 60 * 1000;
server.headersTimeout = 31 * 60 * 1000;

// Setup WebSocket Server for Realtime Sync
const WebSocket = require('ws');
const wss = new WebSocket.Server({ noServer: true });

const clients = new Set();

wss.on('connection', (ws) => {
  clients.add(ws);
  console.log(`Client connected. Total clients: ${clients.size}`);
  
  ws.on('close', () => {
    clients.delete(ws);
    console.log(`Client disconnected. Total clients: ${clients.size}`);
  });
});

server.on('upgrade', (request, socket, head) => {
  const pathname = request.url;
  if (pathname === '/ws' || pathname === '/ws/') {
    wss.handleUpgrade(request, socket, head, (ws) => {
      wss.emit('connection', ws, request);
    });
  } else {
    socket.destroy();
  }
});

broadcast = (data) => {
  const payload = JSON.stringify(data);
  for (const client of clients) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(payload);
    }
  }
};
