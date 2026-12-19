import { boolean, customType, integer, pgTable, primaryKey, real, serial, text, timestamp, unique } from "drizzle-orm/pg-core";

const bytea = customType<{ data: Buffer; driverData: Buffer | Uint8Array }>({
  dataType: () => "bytea",
  fromDriver: (v) => Buffer.from(v),
});

// ---------------------------------------------------------------- logins
// Better Auth's tables. Field names must stay as Better Auth expects them.

export const user = pgTable("user", {
  id: text("id").primaryKey(),
  name: text("name").notNull(),
  email: text("email").notNull().unique(),
  emailVerified: boolean("email_verified").notNull().default(false),
  image: text("image"),
  /** "admin" runs the dashboard; "teacher" uses the phone app. */
  role: text("role").notNull().default("teacher"),
  /** When the last invite email went out. Null for admins. */
  invitedAt: timestamp("invited_at"),
  /** Last login, so the admin sees which invited teachers have started. */
  lastLoginAt: timestamp("last_login_at"),
  createdAt: timestamp("created_at").notNull().defaultNow(),
  updatedAt: timestamp("updated_at").notNull().defaultNow(),
});

export const session = pgTable("session", {
  id: text("id").primaryKey(),
  expiresAt: timestamp("expires_at").notNull(),
  token: text("token").notNull().unique(),
  createdAt: timestamp("created_at").notNull().defaultNow(),
  updatedAt: timestamp("updated_at").notNull().defaultNow(),
  ipAddress: text("ip_address"),
  userAgent: text("user_agent"),
  userId: text("user_id").notNull().references(() => user.id, { onDelete: "cascade" }),
});

export const account = pgTable("account", {
  id: text("id").primaryKey(),
  accountId: text("account_id").notNull(),
  providerId: text("provider_id").notNull(),
  userId: text("user_id").notNull().references(() => user.id, { onDelete: "cascade" }),
  accessToken: text("access_token"),
  refreshToken: text("refresh_token"),
  idToken: text("id_token"),
  accessTokenExpiresAt: timestamp("access_token_expires_at"),
  refreshTokenExpiresAt: timestamp("refresh_token_expires_at"),
  scope: text("scope"),
  password: text("password"),
  createdAt: timestamp("created_at").notNull().defaultNow(),
  updatedAt: timestamp("updated_at").notNull().defaultNow(),
});

/** Login codes waiting to be typed in. */
export const verification = pgTable("verification", {
  id: text("id").primaryKey(),
  identifier: text("identifier").notNull(),
  value: text("value").notNull(),
  expiresAt: timestamp("expires_at").notNull(),
  createdAt: timestamp("created_at").notNull().defaultNow(),
  updatedAt: timestamp("updated_at").notNull().defaultNow(),
});

// ---------------------------------------------------------------- school

export const classes = pgTable("classes", {
  id: serial("id").primaryKey(),
  /** "BEL" or "Class 8" */
  name: text("name").notNull(),
  /** "III/I" or "A"; empty when the school has one section. */
  section: text("section").notNull().default(""),
  createdAt: timestamp("created_at").notNull().defaultNow(),
});

export const students = pgTable(
  "students",
  {
    id: serial("id").primaryKey(),
    classId: integer("class_id").notNull().references(() => classes.id, { onDelete: "cascade" }),
    /** As the school writes it: "PUR080BEL016" or "16". */
    roll: text("roll").notNull(),
    /** The digits at the end of the roll (16). What the app reads off a sheet. */
    rollNo: integer("roll_no").notNull(),
    name: text("name").notNull(),
  },
  (t) => [unique().on(t.classId, t.rollNo), unique().on(t.classId, t.roll)],
);

/** Which teacher teaches which subject to which class. */
export const assignments = pgTable(
  "assignments",
  {
    id: serial("id").primaryKey(),
    classId: integer("class_id").notNull().references(() => classes.id, { onDelete: "cascade" }),
    teacherId: text("teacher_id").notNull().references(() => user.id, { onDelete: "cascade" }),
    subject: text("subject").notNull(),
  },
  (t) => [unique().on(t.classId, t.teacherId, t.subject)],
);

// ---------------------------------------------------------------- exams and marks
// Written by teachers from the phone app (app/api/app/sync).

/** One test of one subject, e.g. "Maths, First Terminal". */
export const exams = pgTable("exams", {
  /** Made on the phone (a UUID), so an exam created offline keeps its id. */
  id: text("id").primaryKey(),
  classId: integer("class_id").notNull().references(() => classes.id, { onDelete: "cascade" }),
  subject: text("subject").notNull(),
  title: text("title").notNull(),
  fullMarks: real("full_marks").notNull(),
  createdBy: text("created_by").references(() => user.id, { onDelete: "set null" }),
  createdAt: timestamp("created_at").notNull().defaultNow(),
  updatedAt: timestamp("updated_at").notNull().defaultNow(),
});

/** One student's result in one exam. The newest change wins (updatedAt from the phone). */
export const marks = pgTable(
  "marks",
  {
    examId: text("exam_id").notNull().references(() => exams.id, { onDelete: "cascade" }),
    studentId: integer("student_id").notNull().references(() => students.id, { onDelete: "cascade" }),
    /** Null when absent. */
    marks: real("marks"),
    /** ok, flagged (the reader was unsure), edited (typed by the teacher) or absent */
    status: text("status").notNull(),
    updatedAt: timestamp("updated_at").notNull(),
    updatedBy: text("updated_by").references(() => user.id, { onDelete: "set null" }),
  },
  (t) => [primaryKey({ columns: [t.examId, t.studentId] })],
);

/** Where the marks, roll and name are on the class's printed cover. */
export const sheetTemplates = pgTable("sheet_templates", {
  classId: integer("class_id").primaryKey().references(() => classes.id, { onDelete: "cascade" }),
  /** The teacher's reference photo, JPEG. */
  photo: bytea("photo").notNull(),
  /** Each box is "left,top,right,bottom" in 0-1 fractions of the photo. */
  marksBox: text("marks_box").notNull(),
  rollBox: text("roll_box").notNull(),
  nameBox: text("name_box").notNull(),
  updatedAt: timestamp("updated_at").notNull().defaultNow(),
  updatedBy: text("updated_by").references(() => user.id, { onDelete: "set null" }),
});