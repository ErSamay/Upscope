SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: accounts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.accounts (
    id bigint NOT NULL,
    name character varying NOT NULL,
    timezone character varying DEFAULT 'Etc/UTC'::character varying NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.accounts ALTER COLUMN id SET (pg_attver=59823216);
ALTER TABLE ONLY public.accounts ALTER COLUMN name SET (pg_attver=59823216);
ALTER TABLE ONLY public.accounts ALTER COLUMN timezone SET (pg_attver=59823216);
ALTER TABLE ONLY public.accounts ALTER COLUMN created_at SET (pg_attver=59823216);
ALTER TABLE ONLY public.accounts ALTER COLUMN updated_at SET (pg_attver=59823216);


--
-- Name: accounts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.accounts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: accounts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.accounts_id_seq OWNED BY public.accounts.id;


--
-- Name: active_admin_comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_admin_comments (
    id bigint NOT NULL,
    namespace character varying,
    body text,
    resource_type character varying,
    resource_id bigint,
    author_type character varying,
    author_id bigint,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN id SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN namespace SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN body SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN resource_type SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN resource_id SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN author_type SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN author_id SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN created_at SET (pg_attver=59842664);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN updated_at SET (pg_attver=59842664);


--
-- Name: active_admin_comments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_admin_comments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_admin_comments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_admin_comments_id_seq OWNED BY public.active_admin_comments.id;


--
-- Name: admin_users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_users (
    id bigint NOT NULL,
    email character varying DEFAULT ''::character varying NOT NULL,
    encrypted_password character varying DEFAULT ''::character varying NOT NULL,
    reset_password_token character varying,
    reset_password_sent_at timestamp(6) with time zone,
    remember_created_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.admin_users ALTER COLUMN id SET (pg_attver=59862512);
ALTER TABLE ONLY public.admin_users ALTER COLUMN email SET (pg_attver=59862512);
ALTER TABLE ONLY public.admin_users ALTER COLUMN encrypted_password SET (pg_attver=59862512);
ALTER TABLE ONLY public.admin_users ALTER COLUMN reset_password_token SET (pg_attver=59862512);
ALTER TABLE ONLY public.admin_users ALTER COLUMN reset_password_sent_at SET (pg_attver=59862512);
ALTER TABLE ONLY public.admin_users ALTER COLUMN remember_created_at SET (pg_attver=59862512);
ALTER TABLE ONLY public.admin_users ALTER COLUMN created_at SET (pg_attver=59862512);
ALTER TABLE ONLY public.admin_users ALTER COLUMN updated_at SET (pg_attver=59862512);


--
-- Name: admin_users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.admin_users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: admin_users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.admin_users_id_seq OWNED BY public.admin_users.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN key SET (pg_attver=59882808);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN value SET (pg_attver=59882808);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN created_at SET (pg_attver=59882808);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN updated_at SET (pg_attver=59882808);


--
-- Name: check_results; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_results (
    id bigint NOT NULL,
    checked_at timestamp with time zone NOT NULL,
    check_id bigint NOT NULL,
    passed boolean NOT NULL,
    response_time_ms integer,
    status_code integer,
    error_code character varying,
    error_message character varying,
    details jsonb DEFAULT '{}'::jsonb NOT NULL
)
PARTITION BY RANGE (checked_at);
ALTER TABLE ONLY public.check_results ALTER COLUMN id SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN checked_at SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN check_id SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN passed SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN response_time_ms SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN status_code SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN error_code SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN error_message SET (pg_attver=60466864);
ALTER TABLE ONLY public.check_results ALTER COLUMN details SET (pg_attver=60466864);


--
-- Name: check_results_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_results_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_results_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_results_id_seq OWNED BY public.check_results.id;


--
-- Name: check_results_2026_12; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_results_2026_12 (
    id bigint DEFAULT nextval('public.check_results_id_seq'::regclass) NOT NULL,
    checked_at timestamp with time zone NOT NULL,
    check_id bigint NOT NULL,
    passed boolean NOT NULL,
    response_time_ms integer,
    status_code integer,
    error_code character varying,
    error_message character varying,
    details jsonb DEFAULT '{}'::jsonb NOT NULL
);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN id SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN checked_at SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN check_id SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN passed SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN response_time_ms SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN status_code SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN error_code SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN error_message SET (pg_attver=60484360);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN details SET (pg_attver=60484360);


--
-- Name: check_results_2027_01; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_results_2027_01 (
    id bigint DEFAULT nextval('public.check_results_id_seq'::regclass) NOT NULL,
    checked_at timestamp with time zone NOT NULL,
    check_id bigint NOT NULL,
    passed boolean NOT NULL,
    response_time_ms integer,
    status_code integer,
    error_code character varying,
    error_message character varying,
    details jsonb DEFAULT '{}'::jsonb NOT NULL
);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN id SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN checked_at SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN check_id SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN passed SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN response_time_ms SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN status_code SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN error_code SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN error_message SET (pg_attver=60508696);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN details SET (pg_attver=60508696);


--
-- Name: check_results_2027_02; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_results_2027_02 (
    id bigint DEFAULT nextval('public.check_results_id_seq'::regclass) NOT NULL,
    checked_at timestamp with time zone NOT NULL,
    check_id bigint NOT NULL,
    passed boolean NOT NULL,
    response_time_ms integer,
    status_code integer,
    error_code character varying,
    error_message character varying,
    details jsonb DEFAULT '{}'::jsonb NOT NULL
);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN id SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN checked_at SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN check_id SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN passed SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN response_time_ms SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN status_code SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN error_code SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN error_message SET (pg_attver=60535256);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN details SET (pg_attver=60535256);


--
-- Name: check_stats_daily; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_stats_daily (
    id bigint NOT NULL,
    check_id bigint NOT NULL,
    bucket_date date NOT NULL,
    checks_count integer DEFAULT 0 NOT NULL,
    failures_count integer DEFAULT 0 NOT NULL,
    responses_count integer DEFAULT 0 NOT NULL,
    response_time_sum_ms bigint DEFAULT 0 NOT NULL,
    response_time_min_ms integer,
    response_time_max_ms integer
);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN id SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN check_id SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN bucket_date SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN checks_count SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN failures_count SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN responses_count SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN response_time_sum_ms SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN response_time_min_ms SET (pg_attver=60595328);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN response_time_max_ms SET (pg_attver=60595328);


--
-- Name: check_stats_daily_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_stats_daily_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_stats_daily_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_stats_daily_id_seq OWNED BY public.check_stats_daily.id;


--
-- Name: check_stats_hourly; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_stats_hourly (
    id bigint NOT NULL,
    check_id bigint NOT NULL,
    bucket_start timestamp(6) with time zone NOT NULL,
    checks_count integer DEFAULT 0 NOT NULL,
    failures_count integer DEFAULT 0 NOT NULL,
    responses_count integer DEFAULT 0 NOT NULL,
    response_time_sum_ms bigint DEFAULT 0 NOT NULL,
    response_time_min_ms integer,
    response_time_max_ms integer
);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN id SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN check_id SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN bucket_start SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN checks_count SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN failures_count SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN responses_count SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN response_time_sum_ms SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN response_time_min_ms SET (pg_attver=60570240);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN response_time_max_ms SET (pg_attver=60570240);


--
-- Name: check_stats_hourly_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_stats_hourly_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_stats_hourly_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_stats_hourly_id_seq OWNED BY public.check_stats_hourly.id;


--
-- Name: checks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.checks (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    name character varying NOT NULL,
    kind character varying DEFAULT 'http'::character varying NOT NULL,
    target character varying NOT NULL,
    interval_seconds integer DEFAULT 300 NOT NULL,
    timeout_seconds integer DEFAULT 30 NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    settings jsonb DEFAULT '{}'::jsonb NOT NULL,
    next_check_at timestamp(6) with time zone,
    last_checked_at timestamp(6) with time zone,
    status_changed_at timestamp(6) with time zone,
    consecutive_failures integer DEFAULT 0 NOT NULL,
    first_failure_at timestamp(6) with time zone,
    last_response_time_ms integer,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.checks ALTER COLUMN id SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN account_id SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN name SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN kind SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN target SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN interval_seconds SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN timeout_seconds SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN status SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN settings SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN next_check_at SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN last_checked_at SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN status_changed_at SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN consecutive_failures SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN first_failure_at SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN last_response_time_ms SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN created_at SET (pg_attver=59895984);
ALTER TABLE ONLY public.checks ALTER COLUMN updated_at SET (pg_attver=59895984);


--
-- Name: checks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.checks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: checks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.checks_id_seq OWNED BY public.checks.id;


--
-- Name: memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.memberships (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    user_id bigint NOT NULL,
    role character varying DEFAULT 'owner'::character varying NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.memberships ALTER COLUMN id SET (pg_attver=59924704);
ALTER TABLE ONLY public.memberships ALTER COLUMN account_id SET (pg_attver=59924704);
ALTER TABLE ONLY public.memberships ALTER COLUMN user_id SET (pg_attver=59924704);
ALTER TABLE ONLY public.memberships ALTER COLUMN role SET (pg_attver=59924704);
ALTER TABLE ONLY public.memberships ALTER COLUMN created_at SET (pg_attver=59924704);
ALTER TABLE ONLY public.memberships ALTER COLUMN updated_at SET (pg_attver=59924704);


--
-- Name: memberships_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.memberships_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: memberships_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.memberships_id_seq OWNED BY public.memberships.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);
ALTER TABLE ONLY public.schema_migrations ALTER COLUMN version SET (pg_attver=59943184);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    name character varying NOT NULL,
    timezone character varying DEFAULT 'Etc/UTC'::character varying NOT NULL,
    email character varying DEFAULT ''::character varying NOT NULL,
    encrypted_password character varying DEFAULT ''::character varying NOT NULL,
    reset_password_token character varying,
    reset_password_sent_at timestamp(6) with time zone,
    remember_created_at timestamp(6) with time zone,
    confirmation_token character varying,
    confirmed_at timestamp(6) with time zone,
    confirmation_sent_at timestamp(6) with time zone,
    unconfirmed_email character varying,
    failed_attempts integer DEFAULT 0 NOT NULL,
    unlock_token character varying,
    locked_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.users ALTER COLUMN id SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN name SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN timezone SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN email SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN encrypted_password SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN reset_password_token SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN reset_password_sent_at SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN remember_created_at SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN confirmation_token SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN confirmed_at SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN confirmation_sent_at SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN unconfirmed_email SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN failed_attempts SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN unlock_token SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN locked_at SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN created_at SET (pg_attver=59955208);
ALTER TABLE ONLY public.users ALTER COLUMN updated_at SET (pg_attver=59955208);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: check_results_2026_12; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results ATTACH PARTITION public.check_results_2026_12 FOR VALUES FROM ('2026-12-01 00:00:00+00') TO ('2027-01-01 00:00:00+00');


--
-- Name: check_results_2027_01; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results ATTACH PARTITION public.check_results_2027_01 FOR VALUES FROM ('2027-01-01 00:00:00+00') TO ('2027-02-01 00:00:00+00');


--
-- Name: check_results_2027_02; Type: TABLE ATTACH; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results ATTACH PARTITION public.check_results_2027_02 FOR VALUES FROM ('2027-02-01 00:00:00+00') TO ('2027-03-01 00:00:00+00');


--
-- Name: accounts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts ALTER COLUMN id SET DEFAULT nextval('public.accounts_id_seq'::regclass);


--
-- Name: active_admin_comments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN id SET DEFAULT nextval('public.active_admin_comments_id_seq'::regclass);


--
-- Name: admin_users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_users ALTER COLUMN id SET DEFAULT nextval('public.admin_users_id_seq'::regclass);


--
-- Name: check_results id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results ALTER COLUMN id SET DEFAULT nextval('public.check_results_id_seq'::regclass);


--
-- Name: check_stats_daily id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN id SET DEFAULT nextval('public.check_stats_daily_id_seq'::regclass);


--
-- Name: check_stats_hourly id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN id SET DEFAULT nextval('public.check_stats_hourly_id_seq'::regclass);


--
-- Name: checks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checks ALTER COLUMN id SET DEFAULT nextval('public.checks_id_seq'::regclass);


--
-- Name: memberships id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships ALTER COLUMN id SET DEFAULT nextval('public.memberships_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: accounts accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.accounts
    ADD CONSTRAINT accounts_pkey PRIMARY KEY (id);


--
-- Name: active_admin_comments active_admin_comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_admin_comments
    ADD CONSTRAINT active_admin_comments_pkey PRIMARY KEY (id);


--
-- Name: admin_users admin_users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_users
    ADD CONSTRAINT admin_users_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: check_results check_results_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results
    ADD CONSTRAINT check_results_pkey PRIMARY KEY (id, checked_at);


--
-- Name: check_results_2026_12 check_results_2026_12_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results_2026_12
    ADD CONSTRAINT check_results_2026_12_pkey PRIMARY KEY (id, checked_at);


--
-- Name: check_results_2027_01 check_results_2027_01_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results_2027_01
    ADD CONSTRAINT check_results_2027_01_pkey PRIMARY KEY (id, checked_at);


--
-- Name: check_results_2027_02 check_results_2027_02_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_results_2027_02
    ADD CONSTRAINT check_results_2027_02_pkey PRIMARY KEY (id, checked_at);


--
-- Name: check_stats_daily check_stats_daily_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_daily
    ADD CONSTRAINT check_stats_daily_pkey PRIMARY KEY (id);


--
-- Name: check_stats_hourly check_stats_hourly_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_hourly
    ADD CONSTRAINT check_stats_hourly_pkey PRIMARY KEY (id);


--
-- Name: checks checks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checks
    ADD CONSTRAINT checks_pkey PRIMARY KEY (id);


--
-- Name: memberships memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT memberships_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: index_check_results_on_check_id_and_checked_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_results_on_check_id_and_checked_at ON ONLY public.check_results USING btree (check_id, checked_at DESC);


--
-- Name: check_results_2026_12_check_id_checked_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX check_results_2026_12_check_id_checked_at_idx ON public.check_results_2026_12 USING btree (check_id, checked_at DESC);


--
-- Name: check_results_2027_01_check_id_checked_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX check_results_2027_01_check_id_checked_at_idx ON public.check_results_2027_01 USING btree (check_id, checked_at DESC);


--
-- Name: check_results_2027_02_check_id_checked_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX check_results_2027_02_check_id_checked_at_idx ON public.check_results_2027_02 USING btree (check_id, checked_at DESC);


--
-- Name: index_active_admin_comments_on_author; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_admin_comments_on_author ON public.active_admin_comments USING btree (author_type, author_id);


--
-- Name: index_active_admin_comments_on_namespace; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_admin_comments_on_namespace ON public.active_admin_comments USING btree (namespace);


--
-- Name: index_active_admin_comments_on_resource; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_admin_comments_on_resource ON public.active_admin_comments USING btree (resource_type, resource_id);


--
-- Name: index_admin_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_admin_users_on_email ON public.admin_users USING btree (email);


--
-- Name: index_admin_users_on_reset_password_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_admin_users_on_reset_password_token ON public.admin_users USING btree (reset_password_token);


--
-- Name: index_check_stats_daily_on_check_id_and_bucket_date; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_check_stats_daily_on_check_id_and_bucket_date ON public.check_stats_daily USING btree (check_id, bucket_date);


--
-- Name: index_check_stats_hourly_on_check_id_and_bucket_start; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_check_stats_hourly_on_check_id_and_bucket_start ON public.check_stats_hourly USING btree (check_id, bucket_start);


--
-- Name: index_checks_on_account_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_checks_on_account_id_and_name ON public.checks USING btree (account_id, lower((name)::text));


--
-- Name: index_checks_on_account_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_checks_on_account_id_and_status ON public.checks USING btree (account_id, status);


--
-- Name: index_checks_on_next_check_at_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_checks_on_next_check_at_active ON public.checks USING btree (next_check_at) WHERE ((status)::text <> ALL (ARRAY[('paused'::character varying)::text, ('maintenance'::character varying)::text]));


--
-- Name: index_memberships_on_account_id_and_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_memberships_on_account_id_and_user_id ON public.memberships USING btree (account_id, user_id);


--
-- Name: index_memberships_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_memberships_on_user_id ON public.memberships USING btree (user_id);


--
-- Name: index_users_on_confirmation_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_confirmation_token ON public.users USING btree (confirmation_token);


--
-- Name: index_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email ON public.users USING btree (email);


--
-- Name: index_users_on_reset_password_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_reset_password_token ON public.users USING btree (reset_password_token);


--
-- Name: index_users_on_unlock_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_unlock_token ON public.users USING btree (unlock_token);


--
-- Name: check_results_2026_12_check_id_checked_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_check_results_on_check_id_and_checked_at ATTACH PARTITION public.check_results_2026_12_check_id_checked_at_idx;


--
-- Name: check_results_2026_12_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.check_results_pkey ATTACH PARTITION public.check_results_2026_12_pkey;


--
-- Name: check_results_2027_01_check_id_checked_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_check_results_on_check_id_and_checked_at ATTACH PARTITION public.check_results_2027_01_check_id_checked_at_idx;


--
-- Name: check_results_2027_01_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.check_results_pkey ATTACH PARTITION public.check_results_2027_01_pkey;


--
-- Name: check_results_2027_02_check_id_checked_at_idx; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.index_check_results_on_check_id_and_checked_at ATTACH PARTITION public.check_results_2027_02_check_id_checked_at_idx;


--
-- Name: check_results_2027_02_pkey; Type: INDEX ATTACH; Schema: public; Owner: -
--

ALTER INDEX public.check_results_pkey ATTACH PARTITION public.check_results_2027_02_pkey;


--
-- Name: check_stats_hourly fk_rails_1180bd3d67; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_hourly
    ADD CONSTRAINT fk_rails_1180bd3d67 FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: checks fk_rails_36fd524c62; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checks
    ADD CONSTRAINT fk_rails_36fd524c62 FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- Name: check_stats_daily fk_rails_50494167b2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_daily
    ADD CONSTRAINT fk_rails_50494167b2 FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: memberships fk_rails_99326fb65d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT fk_rails_99326fb65d FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: memberships fk_rails_edbc202c67; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT fk_rails_edbc202c67 FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261209140003'),
('20261209140002'),
('20261209140001'),
('20261209130001'),
('20261209120003'),
('20261209120002'),
('20261209120001'),
('20261207113642'),
('20261207113641');

