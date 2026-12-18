import 'package:coim_flutter_erdviewer/erdviewer.dart';

final class SampleSqlSchema {
  const SampleSqlSchema({
    required this.id,
    required this.title,
    required this.dialect,
    required this.description,
    required this.sql,
  });

  final String id;
  final String title;
  final ErdDialect dialect;
  final String description;
  final String sql;
}

const List<SampleSqlSchema> sampleSqlSchemas = <SampleSqlSchema>[
  SampleSqlSchema(
    id: 'pg_ecommerce',
    title: 'PostgreSQL E-Commerce',
    dialect: ErdDialect.postgresql,
    description: 'Multi-schema commerce model with composite PK, FK, partial index, and self-ref category tree.',
    sql: '''
CREATE TABLE auth.users (
  id BIGSERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE,
  full_name VARCHAR(120) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE catalog.categories (
  id BIGSERIAL PRIMARY KEY,
  parent_id BIGINT REFERENCES catalog.categories(id) ON DELETE SET NULL,
  slug VARCHAR(120) NOT NULL UNIQUE,
  title VARCHAR(160) NOT NULL
);

CREATE TABLE catalog.products (
  id BIGSERIAL PRIMARY KEY,
  category_id BIGINT NOT NULL REFERENCES catalog.categories(id),
  sku VARCHAR(64) NOT NULL UNIQUE,
  price NUMERIC(12,2) NOT NULL CHECK (price >= 0),
  active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE sales.orders (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  status VARCHAR(32) NOT NULL DEFAULT 'pending',
  total NUMERIC(12,2) NOT NULL
);

CREATE TABLE sales.order_items (
  order_id BIGINT NOT NULL REFERENCES sales.orders(id) ON DELETE CASCADE,
  product_id BIGINT NOT NULL REFERENCES catalog.products(id),
  quantity INT NOT NULL CHECK (quantity > 0),
  unit_price NUMERIC(12,2) NOT NULL,
  PRIMARY KEY (order_id, product_id)
);

CREATE INDEX idx_orders_open ON sales.orders (user_id, status) WHERE status = 'pending';
''',
  ),
  SampleSqlSchema(
    id: 'mysql_saas',
    title: 'MySQL SaaS Multi-Tenant',
    dialect: ErdDialect.mysql,
    description: 'Backtick-quoted SaaS tenant workspace schema with AUTO_INCREMENT and InnoDB options.',
    sql: '''
CREATE TABLE `organizations` (
  `id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `slug` VARCHAR(100) NOT NULL UNIQUE,
  `plan` VARCHAR(32) NOT NULL DEFAULT 'starter'
) ENGINE=InnoDB;

CREATE TABLE `members` (
  `id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `org_id` BIGINT NOT NULL,
  `email` VARCHAR(255) NOT NULL UNIQUE,
  `role` VARCHAR(32) NOT NULL DEFAULT 'editor',
  FOREIGN KEY (`org_id`) REFERENCES `organizations`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE `projects` (
  `id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
  `org_id` BIGINT NOT NULL,
  `owner_id` BIGINT NOT NULL,
  `title` VARCHAR(160) NOT NULL,
  FOREIGN KEY (`org_id`) REFERENCES `organizations`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`owner_id`) REFERENCES `members`(`id`)
) ENGINE=InnoDB;
''',
  ),
  SampleSqlSchema(
    id: 'sqlite_analytics',
    title: 'SQLite Event Analytics',
    dialect: ErdDialect.sqlite,
    description: 'Compact local telemetry schema with AUTOINCREMENT and inline foreign keys.',
    sql: '''
CREATE TABLE sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  device_id TEXT NOT NULL,
  started_at TEXT NOT NULL
);

CREATE TABLE events (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  session_id INTEGER NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  event_name TEXT NOT NULL,
  payload_json TEXT,
  created_at TEXT NOT NULL
);

CREATE TABLE funnels (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL UNIQUE,
  target_event TEXT NOT NULL
);
''',
  ),
  SampleSqlSchema(
    id: 'mssql_hr',
    title: 'SQL Server HR Core',
    dialect: ErdDialect.sqlServer,
    description: 'Bracket-quoted HR schema using IDENTITY(1,1) and departmental hierarchy.',
    sql: '''
CREATE TABLE [dbo].[Departments] (
  [DepartmentId] INT IDENTITY(1,1) PRIMARY KEY,
  [Name] NVARCHAR(120) NOT NULL UNIQUE,
  [ParentId] INT NULL REFERENCES [dbo].[Departments]([DepartmentId])
);

CREATE TABLE [dbo].[Employees] (
  [EmployeeId] INT IDENTITY(1,1) PRIMARY KEY,
  [DepartmentId] INT NOT NULL REFERENCES [dbo].[Departments]([DepartmentId]),
  [Email] NVARCHAR(255) NOT NULL UNIQUE,
  [Title] NVARCHAR(120) NOT NULL
);

CREATE TABLE [dbo].[Reviews] (
  [ReviewId] INT IDENTITY(1,1) PRIMARY KEY,
  [EmployeeId] INT NOT NULL REFERENCES [dbo].[Employees]([EmployeeId]) ON DELETE CASCADE,
  [Score] INT NOT NULL,
  [Quarter] VARCHAR(16) NOT NULL
);
''',
  ),
];
