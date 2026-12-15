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

--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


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
    updated_at timestamp(6) with time zone NOT NULL,
    storm_protection_enabled boolean DEFAULT false NOT NULL,
    storm_threshold_type character varying DEFAULT 'count'::character varying NOT NULL,
    storm_threshold_value integer DEFAULT 5 NOT NULL,
    storm_window_seconds integer DEFAULT 300 NOT NULL,
    plan_key character varying DEFAULT 'free'::character varying NOT NULL
);
ALTER TABLE ONLY public.accounts ALTER COLUMN id SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN name SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN timezone SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN created_at SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN updated_at SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN storm_protection_enabled SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN storm_threshold_type SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN storm_threshold_value SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN storm_window_seconds SET (pg_attver=339426528);
ALTER TABLE ONLY public.accounts ALTER COLUMN plan_key SET (pg_attver=345769408);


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
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN id SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN namespace SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN body SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN resource_type SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN resource_id SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN author_type SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN author_id SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN created_at SET (pg_attver=339452744);
ALTER TABLE ONLY public.active_admin_comments ALTER COLUMN updated_at SET (pg_attver=339452744);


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
-- Name: active_storage_attachments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_attachments (
    id bigint NOT NULL,
    name character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    blob_id bigint NOT NULL,
    created_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET (pg_attver=339472704);
ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN name SET (pg_attver=339472704);
ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN record_type SET (pg_attver=339472704);
ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN record_id SET (pg_attver=339472704);
ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN blob_id SET (pg_attver=339472704);
ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN created_at SET (pg_attver=339472704);


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_attachments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_attachments_id_seq OWNED BY public.active_storage_attachments.id;


--
-- Name: active_storage_blobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_blobs (
    id bigint NOT NULL,
    key character varying NOT NULL,
    filename character varying NOT NULL,
    content_type character varying,
    metadata text,
    service_name character varying NOT NULL,
    byte_size bigint NOT NULL,
    checksum character varying,
    created_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN key SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN filename SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN content_type SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN metadata SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN service_name SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN byte_size SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN checksum SET (pg_attver=339490592);
ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN created_at SET (pg_attver=339490592);


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_blobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_blobs_id_seq OWNED BY public.active_storage_blobs.id;


--
-- Name: active_storage_variant_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_variant_records (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    variation_digest character varying NOT NULL
);
ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET (pg_attver=339509984);
ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN blob_id SET (pg_attver=339509984);
ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN variation_digest SET (pg_attver=339509984);


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_variant_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_variant_records_id_seq OWNED BY public.active_storage_variant_records.id;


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
ALTER TABLE ONLY public.admin_users ALTER COLUMN id SET (pg_attver=339526664);
ALTER TABLE ONLY public.admin_users ALTER COLUMN email SET (pg_attver=339526664);
ALTER TABLE ONLY public.admin_users ALTER COLUMN encrypted_password SET (pg_attver=339526664);
ALTER TABLE ONLY public.admin_users ALTER COLUMN reset_password_token SET (pg_attver=339526664);
ALTER TABLE ONLY public.admin_users ALTER COLUMN reset_password_sent_at SET (pg_attver=339526664);
ALTER TABLE ONLY public.admin_users ALTER COLUMN remember_created_at SET (pg_attver=339526664);
ALTER TABLE ONLY public.admin_users ALTER COLUMN created_at SET (pg_attver=339526664);
ALTER TABLE ONLY public.admin_users ALTER COLUMN updated_at SET (pg_attver=339526664);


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
-- Name: alert_channels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alert_channels (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    kind character varying NOT NULL,
    name character varying NOT NULL,
    membership_id bigint,
    config jsonb DEFAULT '{}'::jsonb NOT NULL,
    notify_down boolean DEFAULT true NOT NULL,
    notify_up boolean DEFAULT true NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL,
    notify_expiry boolean DEFAULT true NOT NULL,
    secret_config text,
    disabled_at timestamp(6) with time zone,
    disabled_reason character varying(255),
    link_code character varying,
    link_code_expires_at timestamp(6) with time zone
);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN id SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN account_id SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN kind SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN name SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN membership_id SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN config SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN notify_down SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN notify_up SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN created_at SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN updated_at SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN notify_expiry SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN secret_config SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN disabled_at SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN disabled_reason SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN link_code SET (pg_attver=339546976);
ALTER TABLE ONLY public.alert_channels ALTER COLUMN link_code_expires_at SET (pg_attver=339546976);


--
-- Name: alert_channels_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.alert_channels_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: alert_channels_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.alert_channels_id_seq OWNED BY public.alert_channels.id;


--
-- Name: alert_deliveries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alert_deliveries (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    incident_id bigint,
    alert_channel_id bigint NOT NULL,
    event character varying NOT NULL,
    sequence integer DEFAULT 0 NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    sent_at timestamp(6) with time zone,
    error_message character varying,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL,
    expiry_reminder_id bigint,
    deliver_after timestamp(6) with time zone,
    alert_storm_id bigint,
    CONSTRAINT alert_deliveries_one_of_three_sources CHECK ((num_nonnulls(incident_id, expiry_reminder_id, alert_storm_id) = 1))
);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN id SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN account_id SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN incident_id SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN alert_channel_id SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN event SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN sequence SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN status SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN attempts SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN sent_at SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN error_message SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN created_at SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN updated_at SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN expiry_reminder_id SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN deliver_after SET (pg_attver=339574296);
ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN alert_storm_id SET (pg_attver=339574296);


--
-- Name: alert_deliveries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.alert_deliveries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: alert_deliveries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.alert_deliveries_id_seq OWNED BY public.alert_deliveries.id;


--
-- Name: alert_storms; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alert_storms (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    started_at timestamp(6) with time zone NOT NULL,
    last_incident_at timestamp(6) with time zone NOT NULL,
    ended_at timestamp(6) with time zone,
    incidents_count integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN id SET (pg_attver=339603456);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN account_id SET (pg_attver=339603456);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN started_at SET (pg_attver=339603456);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN last_incident_at SET (pg_attver=339603456);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN ended_at SET (pg_attver=339603456);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN incidents_count SET (pg_attver=339603456);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN created_at SET (pg_attver=339603456);
ALTER TABLE ONLY public.alert_storms ALTER COLUMN updated_at SET (pg_attver=339603456);


--
-- Name: alert_storms_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.alert_storms_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: alert_storms_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.alert_storms_id_seq OWNED BY public.alert_storms.id;


--
-- Name: api_keys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.api_keys (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    created_by_id bigint,
    name character varying(100) NOT NULL,
    access character varying DEFAULT 'read'::character varying NOT NULL,
    token_digest character varying NOT NULL,
    token_prefix character varying NOT NULL,
    last_used_at timestamp(6) with time zone,
    revoked_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.api_keys ALTER COLUMN id SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN account_id SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN created_by_id SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN name SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN access SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN token_digest SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN token_prefix SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN last_used_at SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN revoked_at SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN created_at SET (pg_attver=339616808);
ALTER TABLE ONLY public.api_keys ALTER COLUMN updated_at SET (pg_attver=339616808);


--
-- Name: api_keys_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.api_keys_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: api_keys_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.api_keys_id_seq OWNED BY public.api_keys.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN key SET (pg_attver=339638432);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN value SET (pg_attver=339638432);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN created_at SET (pg_attver=339638432);
ALTER TABLE ONLY public.ar_internal_metadata ALTER COLUMN updated_at SET (pg_attver=339638432);


--
-- Name: check_alert_channels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_alert_channels (
    id bigint NOT NULL,
    check_id bigint NOT NULL,
    alert_channel_id bigint NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    delay_minutes integer DEFAULT 0 NOT NULL,
    repeat_minutes integer DEFAULT 0 NOT NULL
);
ALTER TABLE ONLY public.check_alert_channels ALTER COLUMN id SET (pg_attver=339651368);
ALTER TABLE ONLY public.check_alert_channels ALTER COLUMN check_id SET (pg_attver=339651368);
ALTER TABLE ONLY public.check_alert_channels ALTER COLUMN alert_channel_id SET (pg_attver=339651368);
ALTER TABLE ONLY public.check_alert_channels ALTER COLUMN created_at SET (pg_attver=339651368);
ALTER TABLE ONLY public.check_alert_channels ALTER COLUMN delay_minutes SET (pg_attver=339651368);
ALTER TABLE ONLY public.check_alert_channels ALTER COLUMN repeat_minutes SET (pg_attver=339651368);


--
-- Name: check_alert_channels_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_alert_channels_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_alert_channels_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_alert_channels_id_seq OWNED BY public.check_alert_channels.id;


--
-- Name: check_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_groups (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    "position" integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.check_groups ALTER COLUMN id SET (pg_attver=339664280);
ALTER TABLE ONLY public.check_groups ALTER COLUMN account_id SET (pg_attver=339664280);
ALTER TABLE ONLY public.check_groups ALTER COLUMN name SET (pg_attver=339664280);
ALTER TABLE ONLY public.check_groups ALTER COLUMN "position" SET (pg_attver=339664280);
ALTER TABLE ONLY public.check_groups ALTER COLUMN created_at SET (pg_attver=339664280);
ALTER TABLE ONLY public.check_groups ALTER COLUMN updated_at SET (pg_attver=339664280);


--
-- Name: check_groups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_groups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_groups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_groups_id_seq OWNED BY public.check_groups.id;


--
-- Name: check_maintenances; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_maintenances (
    id bigint NOT NULL,
    check_id bigint NOT NULL,
    maintenance_window_id bigint,
    started_at timestamp(6) with time zone NOT NULL,
    ended_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.check_maintenances ALTER COLUMN id SET (pg_attver=339677632);
ALTER TABLE ONLY public.check_maintenances ALTER COLUMN check_id SET (pg_attver=339677632);
ALTER TABLE ONLY public.check_maintenances ALTER COLUMN maintenance_window_id SET (pg_attver=339677632);
ALTER TABLE ONLY public.check_maintenances ALTER COLUMN started_at SET (pg_attver=339677632);
ALTER TABLE ONLY public.check_maintenances ALTER COLUMN ended_at SET (pg_attver=339677632);
ALTER TABLE ONLY public.check_maintenances ALTER COLUMN created_at SET (pg_attver=339677632);
ALTER TABLE ONLY public.check_maintenances ALTER COLUMN updated_at SET (pg_attver=339677632);


--
-- Name: check_maintenances_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_maintenances_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_maintenances_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_maintenances_id_seq OWNED BY public.check_maintenances.id;


--
-- Name: check_pauses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.check_pauses (
    id bigint NOT NULL,
    check_id bigint NOT NULL,
    started_at timestamp(6) with time zone NOT NULL,
    ended_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL,
    reason character varying DEFAULT 'user'::character varying NOT NULL,
    CONSTRAINT check_pauses_ended_after_started CHECK (((ended_at IS NULL) OR (ended_at >= started_at)))
);
ALTER TABLE ONLY public.check_pauses ALTER COLUMN id SET (pg_attver=339689776);
ALTER TABLE ONLY public.check_pauses ALTER COLUMN check_id SET (pg_attver=339689776);
ALTER TABLE ONLY public.check_pauses ALTER COLUMN started_at SET (pg_attver=339689776);
ALTER TABLE ONLY public.check_pauses ALTER COLUMN ended_at SET (pg_attver=339689776);
ALTER TABLE ONLY public.check_pauses ALTER COLUMN created_at SET (pg_attver=339689776);
ALTER TABLE ONLY public.check_pauses ALTER COLUMN updated_at SET (pg_attver=339689776);
ALTER TABLE ONLY public.check_pauses ALTER COLUMN reason SET (pg_attver=345838720);


--
-- Name: check_pauses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.check_pauses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: check_pauses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.check_pauses_id_seq OWNED BY public.check_pauses.id;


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
ALTER TABLE ONLY public.check_results ALTER COLUMN id SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN checked_at SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN check_id SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN passed SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN response_time_ms SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN status_code SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN error_code SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN error_message SET (pg_attver=339707664);
ALTER TABLE ONLY public.check_results ALTER COLUMN details SET (pg_attver=339707664);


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
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN id SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN checked_at SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN check_id SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN passed SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN response_time_ms SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN status_code SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN error_code SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN error_message SET (pg_attver=339721944);
ALTER TABLE ONLY public.check_results_2026_12 ALTER COLUMN details SET (pg_attver=339721944);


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
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN id SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN checked_at SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN check_id SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN passed SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN response_time_ms SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN status_code SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN error_code SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN error_message SET (pg_attver=339739176);
ALTER TABLE ONLY public.check_results_2027_01 ALTER COLUMN details SET (pg_attver=339739176);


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
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN id SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN checked_at SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN check_id SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN passed SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN response_time_ms SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN status_code SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN error_code SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN error_message SET (pg_attver=339760824);
ALTER TABLE ONLY public.check_results_2027_02 ALTER COLUMN details SET (pg_attver=339760824);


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
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN id SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN check_id SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN bucket_date SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN checks_count SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN failures_count SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN responses_count SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN response_time_sum_ms SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN response_time_min_ms SET (pg_attver=339778584);
ALTER TABLE ONLY public.check_stats_daily ALTER COLUMN response_time_max_ms SET (pg_attver=339778584);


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
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN id SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN check_id SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN bucket_start SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN checks_count SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN failures_count SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN responses_count SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN response_time_sum_ms SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN response_time_min_ms SET (pg_attver=339795752);
ALTER TABLE ONLY public.check_stats_hourly ALTER COLUMN response_time_max_ms SET (pg_attver=339795752);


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
    target character varying,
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
    updated_at timestamp(6) with time zone NOT NULL,
    heartbeat_token character varying,
    ssl_expires_at timestamp(6) with time zone,
    ssl_issuer character varying,
    ssl_subject character varying,
    ssl_checked_at timestamp(6) with time zone,
    domain_name character varying,
    domain_expires_at timestamp(6) with time zone,
    domain_checked_at timestamp(6) with time zone,
    domain_lookup_status character varying,
    domain_lookup_error character varying,
    ssl_expiry_reminders boolean DEFAULT true NOT NULL,
    domain_expiry_reminders boolean DEFAULT true NOT NULL,
    secret_settings text,
    check_group_id bigint
);
ALTER TABLE ONLY public.checks ALTER COLUMN id SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN account_id SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN name SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN kind SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN target SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN interval_seconds SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN timeout_seconds SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN status SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN settings SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN next_check_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN last_checked_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN status_changed_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN consecutive_failures SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN first_failure_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN last_response_time_ms SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN created_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN updated_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN heartbeat_token SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN ssl_expires_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN ssl_issuer SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN ssl_subject SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN ssl_checked_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN domain_name SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN domain_expires_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN domain_checked_at SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN domain_lookup_status SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN domain_lookup_error SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN ssl_expiry_reminders SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN domain_expiry_reminders SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN secret_settings SET (pg_attver=339813096);
ALTER TABLE ONLY public.checks ALTER COLUMN check_group_id SET (pg_attver=339813096);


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
-- Name: deletion_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deletion_requests (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    account_id bigint,
    token_digest character varying NOT NULL,
    expires_at timestamp(6) with time zone NOT NULL,
    confirmed_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN id SET (pg_attver=339850600);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN user_id SET (pg_attver=339850600);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN account_id SET (pg_attver=339850600);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN token_digest SET (pg_attver=339850600);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN expires_at SET (pg_attver=339850600);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN confirmed_at SET (pg_attver=339850600);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN created_at SET (pg_attver=339850600);
ALTER TABLE ONLY public.deletion_requests ALTER COLUMN updated_at SET (pg_attver=339850600);


--
-- Name: deletion_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.deletion_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: deletion_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.deletion_requests_id_seq OWNED BY public.deletion_requests.id;


--
-- Name: expiry_reminders; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.expiry_reminders (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    check_id bigint NOT NULL,
    kind character varying NOT NULL,
    expires_at timestamp(6) with time zone NOT NULL,
    days_before integer NOT NULL,
    dispatched boolean NOT NULL,
    created_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN id SET (pg_attver=339869312);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN account_id SET (pg_attver=339869312);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN check_id SET (pg_attver=339869312);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN kind SET (pg_attver=339869312);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN expires_at SET (pg_attver=339869312);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN days_before SET (pg_attver=339869312);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN dispatched SET (pg_attver=339869312);
ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN created_at SET (pg_attver=339869312);


--
-- Name: expiry_reminders_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.expiry_reminders_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: expiry_reminders_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.expiry_reminders_id_seq OWNED BY public.expiry_reminders.id;


--
-- Name: incident_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.incident_events (
    id bigint NOT NULL,
    incident_id bigint NOT NULL,
    kind character varying NOT NULL,
    occurred_at timestamp(6) with time zone NOT NULL,
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.incident_events ALTER COLUMN id SET (pg_attver=339888240);
ALTER TABLE ONLY public.incident_events ALTER COLUMN incident_id SET (pg_attver=339888240);
ALTER TABLE ONLY public.incident_events ALTER COLUMN kind SET (pg_attver=339888240);
ALTER TABLE ONLY public.incident_events ALTER COLUMN occurred_at SET (pg_attver=339888240);
ALTER TABLE ONLY public.incident_events ALTER COLUMN data SET (pg_attver=339888240);
ALTER TABLE ONLY public.incident_events ALTER COLUMN created_at SET (pg_attver=339888240);


--
-- Name: incident_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.incident_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: incident_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.incident_events_id_seq OWNED BY public.incident_events.id;


--
-- Name: incidents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.incidents (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    check_id bigint NOT NULL,
    started_at timestamp(6) with time zone NOT NULL,
    resolved_at timestamp(6) with time zone,
    resolution character varying,
    cause_code character varying NOT NULL,
    cause_message character varying,
    status_code integer,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL,
    alert_storm_id bigint,
    CONSTRAINT incidents_resolved_after_started CHECK (((resolved_at IS NULL) OR (resolved_at >= started_at)))
);
ALTER TABLE ONLY public.incidents ALTER COLUMN id SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN account_id SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN check_id SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN started_at SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN resolved_at SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN resolution SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN cause_code SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN cause_message SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN status_code SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN details SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN created_at SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN updated_at SET (pg_attver=339907168);
ALTER TABLE ONLY public.incidents ALTER COLUMN alert_storm_id SET (pg_attver=339907168);


--
-- Name: incidents_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.incidents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: incidents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.incidents_id_seq OWNED BY public.incidents.id;


--
-- Name: invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invitations (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    invited_by_id bigint,
    email character varying(254) NOT NULL,
    role character varying NOT NULL,
    token_digest character varying NOT NULL,
    expires_at timestamp(6) with time zone NOT NULL,
    accepted_at timestamp(6) with time zone,
    revoked_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.invitations ALTER COLUMN id SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN account_id SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN invited_by_id SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN email SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN role SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN token_digest SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN expires_at SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN accepted_at SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN revoked_at SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN created_at SET (pg_attver=339932744);
ALTER TABLE ONLY public.invitations ALTER COLUMN updated_at SET (pg_attver=339932744);


--
-- Name: invitations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.invitations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: invitations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.invitations_id_seq OWNED BY public.invitations.id;


--
-- Name: maintenance_window_checks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.maintenance_window_checks (
    id bigint NOT NULL,
    maintenance_window_id bigint NOT NULL,
    check_id bigint NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.maintenance_window_checks ALTER COLUMN id SET (pg_attver=339953240);
ALTER TABLE ONLY public.maintenance_window_checks ALTER COLUMN maintenance_window_id SET (pg_attver=339953240);
ALTER TABLE ONLY public.maintenance_window_checks ALTER COLUMN check_id SET (pg_attver=339953240);
ALTER TABLE ONLY public.maintenance_window_checks ALTER COLUMN created_at SET (pg_attver=339953240);
ALTER TABLE ONLY public.maintenance_window_checks ALTER COLUMN updated_at SET (pg_attver=339953240);


--
-- Name: maintenance_window_checks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.maintenance_window_checks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: maintenance_window_checks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.maintenance_window_checks_id_seq OWNED BY public.maintenance_window_checks.id;


--
-- Name: maintenance_windows; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.maintenance_windows (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    kind character varying NOT NULL,
    starts_on date NOT NULL,
    start_time time without time zone NOT NULL,
    duration_minutes integer NOT NULL,
    weekdays integer[] DEFAULT '{}'::integer[] NOT NULL,
    day_of_month integer,
    ends_on date,
    time_zone character varying NOT NULL,
    applies_to_all boolean DEFAULT false NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN id SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN account_id SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN name SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN kind SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN starts_on SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN start_time SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN duration_minutes SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN weekdays SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN day_of_month SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN ends_on SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN time_zone SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN applies_to_all SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN enabled SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN created_at SET (pg_attver=339964488);
ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN updated_at SET (pg_attver=339964488);


--
-- Name: maintenance_windows_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.maintenance_windows_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: maintenance_windows_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.maintenance_windows_id_seq OWNED BY public.maintenance_windows.id;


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
ALTER TABLE ONLY public.memberships ALTER COLUMN id SET (pg_attver=339989424);
ALTER TABLE ONLY public.memberships ALTER COLUMN account_id SET (pg_attver=339989424);
ALTER TABLE ONLY public.memberships ALTER COLUMN user_id SET (pg_attver=339989424);
ALTER TABLE ONLY public.memberships ALTER COLUMN role SET (pg_attver=339989424);
ALTER TABLE ONLY public.memberships ALTER COLUMN created_at SET (pg_attver=339989424);
ALTER TABLE ONLY public.memberships ALTER COLUMN updated_at SET (pg_attver=339989424);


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
-- Name: report_deliveries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.report_deliveries (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    month date NOT NULL,
    sent_at timestamp(6) with time zone,
    recipients_count integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.report_deliveries ALTER COLUMN id SET (pg_attver=340008848);
ALTER TABLE ONLY public.report_deliveries ALTER COLUMN account_id SET (pg_attver=340008848);
ALTER TABLE ONLY public.report_deliveries ALTER COLUMN month SET (pg_attver=340008848);
ALTER TABLE ONLY public.report_deliveries ALTER COLUMN sent_at SET (pg_attver=340008848);
ALTER TABLE ONLY public.report_deliveries ALTER COLUMN recipients_count SET (pg_attver=340008848);
ALTER TABLE ONLY public.report_deliveries ALTER COLUMN created_at SET (pg_attver=340008848);
ALTER TABLE ONLY public.report_deliveries ALTER COLUMN updated_at SET (pg_attver=340008848);


--
-- Name: report_deliveries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.report_deliveries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: report_deliveries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.report_deliveries_id_seq OWNED BY public.report_deliveries.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);
ALTER TABLE ONLY public.schema_migrations ALTER COLUMN version SET (pg_attver=340026328);


--
-- Name: sla_policies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sla_policies (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    target_percent numeric(6,3) NOT NULL,
    warning_percent numeric(6,3) NOT NULL,
    period character varying DEFAULT 'monthly'::character varying NOT NULL,
    covers_all boolean DEFAULT true NOT NULL,
    last_verdict character varying,
    last_verdict_period_start date,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN id SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN account_id SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN name SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN target_percent SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN warning_percent SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN period SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN covers_all SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN last_verdict SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN last_verdict_period_start SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN created_at SET (pg_attver=340037104);
ALTER TABLE ONLY public.sla_policies ALTER COLUMN updated_at SET (pg_attver=340037104);


--
-- Name: sla_policies_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sla_policies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sla_policies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sla_policies_id_seq OWNED BY public.sla_policies.id;


--
-- Name: sla_policy_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sla_policy_groups (
    id bigint NOT NULL,
    sla_policy_id bigint NOT NULL,
    check_group_id bigint NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.sla_policy_groups ALTER COLUMN id SET (pg_attver=340059688);
ALTER TABLE ONLY public.sla_policy_groups ALTER COLUMN sla_policy_id SET (pg_attver=340059688);
ALTER TABLE ONLY public.sla_policy_groups ALTER COLUMN check_group_id SET (pg_attver=340059688);
ALTER TABLE ONLY public.sla_policy_groups ALTER COLUMN created_at SET (pg_attver=340059688);
ALTER TABLE ONLY public.sla_policy_groups ALTER COLUMN updated_at SET (pg_attver=340059688);


--
-- Name: sla_policy_groups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sla_policy_groups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sla_policy_groups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sla_policy_groups_id_seq OWNED BY public.sla_policy_groups.id;


--
-- Name: status_page_checks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.status_page_checks (
    id bigint NOT NULL,
    status_page_id bigint NOT NULL,
    check_id bigint NOT NULL,
    display_name character varying(100),
    "position" integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.status_page_checks ALTER COLUMN id SET (pg_attver=340070664);
ALTER TABLE ONLY public.status_page_checks ALTER COLUMN status_page_id SET (pg_attver=340070664);
ALTER TABLE ONLY public.status_page_checks ALTER COLUMN check_id SET (pg_attver=340070664);
ALTER TABLE ONLY public.status_page_checks ALTER COLUMN display_name SET (pg_attver=340070664);
ALTER TABLE ONLY public.status_page_checks ALTER COLUMN "position" SET (pg_attver=340070664);
ALTER TABLE ONLY public.status_page_checks ALTER COLUMN created_at SET (pg_attver=340070664);
ALTER TABLE ONLY public.status_page_checks ALTER COLUMN updated_at SET (pg_attver=340070664);


--
-- Name: status_page_checks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.status_page_checks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: status_page_checks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.status_page_checks_id_seq OWNED BY public.status_page_checks.id;


--
-- Name: status_page_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.status_page_notifications (
    id bigint NOT NULL,
    status_page_id bigint NOT NULL,
    incident_id bigint NOT NULL,
    event character varying NOT NULL,
    sent_at timestamp(6) with time zone,
    recipients_count integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN id SET (pg_attver=340084488);
ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN status_page_id SET (pg_attver=340084488);
ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN incident_id SET (pg_attver=340084488);
ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN event SET (pg_attver=340084488);
ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN sent_at SET (pg_attver=340084488);
ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN recipients_count SET (pg_attver=340084488);
ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN created_at SET (pg_attver=340084488);


--
-- Name: status_page_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.status_page_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: status_page_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.status_page_notifications_id_seq OWNED BY public.status_page_notifications.id;


--
-- Name: status_page_subscribers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.status_page_subscribers (
    id bigint NOT NULL,
    status_page_id bigint NOT NULL,
    email character varying(254) NOT NULL,
    token character varying(32) NOT NULL,
    confirmation_sent_at timestamp(6) with time zone,
    confirmed_at timestamp(6) with time zone,
    unsubscribed_at timestamp(6) with time zone,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN id SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN status_page_id SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN email SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN token SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN confirmation_sent_at SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN confirmed_at SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN unsubscribed_at SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN created_at SET (pg_attver=340104072);
ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN updated_at SET (pg_attver=340104072);


--
-- Name: status_page_subscribers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.status_page_subscribers_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: status_page_subscribers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.status_page_subscribers_id_seq OWNED BY public.status_page_subscribers.id;


--
-- Name: status_pages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.status_pages (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    name character varying(100) NOT NULL,
    slug character varying(50) NOT NULL,
    show_uptime boolean DEFAULT true NOT NULL,
    show_incidents boolean DEFAULT true NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL,
    accent_color character varying(7) DEFAULT '#5b5bf0'::character varying NOT NULL,
    theme character varying DEFAULT 'system'::character varying NOT NULL,
    homepage_url character varying(2048),
    footer_text character varying(200),
    show_branding boolean DEFAULT true NOT NULL,
    density character varying DEFAULT 'wide'::character varying NOT NULL,
    alignment character varying DEFAULT 'left'::character varying NOT NULL,
    search_indexing boolean DEFAULT true NOT NULL,
    password_enabled boolean DEFAULT false NOT NULL,
    password_digest character varying,
    custom_domain character varying(253),
    domain_status character varying DEFAULT 'none'::character varying NOT NULL,
    domain_checked_at timestamp(6) with time zone,
    domain_verified_at timestamp(6) with time zone,
    domain_pending_since timestamp(6) with time zone,
    domain_dns_answer character varying(255),
    domain_failed_checks integer DEFAULT 0 NOT NULL,
    subscriptions_enabled boolean DEFAULT true NOT NULL,
    subscriber_delay_minutes integer DEFAULT 5 NOT NULL,
    show_groups boolean DEFAULT false NOT NULL
);
ALTER TABLE ONLY public.status_pages ALTER COLUMN id SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN account_id SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN name SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN slug SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN show_uptime SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN show_incidents SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN created_at SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN updated_at SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN accent_color SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN theme SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN homepage_url SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN footer_text SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN show_branding SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN density SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN alignment SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN search_indexing SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN password_enabled SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN password_digest SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN custom_domain SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN domain_status SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN domain_checked_at SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN domain_verified_at SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN domain_pending_since SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN domain_dns_answer SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN domain_failed_checks SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN subscriptions_enabled SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN subscriber_delay_minutes SET (pg_attver=340117512);
ALTER TABLE ONLY public.status_pages ALTER COLUMN show_groups SET (pg_attver=340117512);


--
-- Name: status_pages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.status_pages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: status_pages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.status_pages_id_seq OWNED BY public.status_pages.id;


--
-- Name: taggings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.taggings (
    id bigint NOT NULL,
    tag_id bigint NOT NULL,
    check_id bigint NOT NULL,
    created_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.taggings ALTER COLUMN id SET (pg_attver=340159328);
ALTER TABLE ONLY public.taggings ALTER COLUMN tag_id SET (pg_attver=340159328);
ALTER TABLE ONLY public.taggings ALTER COLUMN check_id SET (pg_attver=340159328);
ALTER TABLE ONLY public.taggings ALTER COLUMN created_at SET (pg_attver=340159328);


--
-- Name: taggings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.taggings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: taggings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.taggings_id_seq OWNED BY public.taggings.id;


--
-- Name: tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tags (
    id bigint NOT NULL,
    account_id bigint NOT NULL,
    name character varying(30) NOT NULL,
    color character varying NOT NULL,
    created_at timestamp(6) with time zone NOT NULL,
    updated_at timestamp(6) with time zone NOT NULL
);
ALTER TABLE ONLY public.tags ALTER COLUMN id SET (pg_attver=340173920);
ALTER TABLE ONLY public.tags ALTER COLUMN account_id SET (pg_attver=340173920);
ALTER TABLE ONLY public.tags ALTER COLUMN name SET (pg_attver=340173920);
ALTER TABLE ONLY public.tags ALTER COLUMN color SET (pg_attver=340173920);
ALTER TABLE ONLY public.tags ALTER COLUMN created_at SET (pg_attver=340173920);
ALTER TABLE ONLY public.tags ALTER COLUMN updated_at SET (pg_attver=340173920);


--
-- Name: tags_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tags_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tags_id_seq OWNED BY public.tags.id;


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
    updated_at timestamp(6) with time zone NOT NULL,
    otp_secret character varying,
    consumed_timestep integer,
    otp_required_for_login boolean DEFAULT false NOT NULL,
    otp_backup_codes character varying[],
    two_factor_enabled_at timestamp(6) with time zone,
    monthly_report_enabled boolean DEFAULT true NOT NULL,
    report_unsubscribe_token character varying
);
ALTER TABLE ONLY public.users ALTER COLUMN id SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN name SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN timezone SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN email SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN encrypted_password SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN reset_password_token SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN reset_password_sent_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN remember_created_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN confirmation_token SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN confirmed_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN confirmation_sent_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN unconfirmed_email SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN failed_attempts SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN unlock_token SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN locked_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN created_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN updated_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN otp_secret SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN consumed_timestep SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN otp_required_for_login SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN otp_backup_codes SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN two_factor_enabled_at SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN monthly_report_enabled SET (pg_attver=340191792);
ALTER TABLE ONLY public.users ALTER COLUMN report_unsubscribe_token SET (pg_attver=340191792);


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
-- Name: active_storage_attachments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET DEFAULT nextval('public.active_storage_attachments_id_seq'::regclass);


--
-- Name: active_storage_blobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET DEFAULT nextval('public.active_storage_blobs_id_seq'::regclass);


--
-- Name: active_storage_variant_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET DEFAULT nextval('public.active_storage_variant_records_id_seq'::regclass);


--
-- Name: admin_users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_users ALTER COLUMN id SET DEFAULT nextval('public.admin_users_id_seq'::regclass);


--
-- Name: alert_channels id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_channels ALTER COLUMN id SET DEFAULT nextval('public.alert_channels_id_seq'::regclass);


--
-- Name: alert_deliveries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_deliveries ALTER COLUMN id SET DEFAULT nextval('public.alert_deliveries_id_seq'::regclass);


--
-- Name: alert_storms id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_storms ALTER COLUMN id SET DEFAULT nextval('public.alert_storms_id_seq'::regclass);


--
-- Name: api_keys id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys ALTER COLUMN id SET DEFAULT nextval('public.api_keys_id_seq'::regclass);


--
-- Name: check_alert_channels id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_alert_channels ALTER COLUMN id SET DEFAULT nextval('public.check_alert_channels_id_seq'::regclass);


--
-- Name: check_groups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_groups ALTER COLUMN id SET DEFAULT nextval('public.check_groups_id_seq'::regclass);


--
-- Name: check_maintenances id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_maintenances ALTER COLUMN id SET DEFAULT nextval('public.check_maintenances_id_seq'::regclass);


--
-- Name: check_pauses id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_pauses ALTER COLUMN id SET DEFAULT nextval('public.check_pauses_id_seq'::regclass);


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
-- Name: deletion_requests id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deletion_requests ALTER COLUMN id SET DEFAULT nextval('public.deletion_requests_id_seq'::regclass);


--
-- Name: expiry_reminders id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.expiry_reminders ALTER COLUMN id SET DEFAULT nextval('public.expiry_reminders_id_seq'::regclass);


--
-- Name: incident_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_events ALTER COLUMN id SET DEFAULT nextval('public.incident_events_id_seq'::regclass);


--
-- Name: incidents id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidents ALTER COLUMN id SET DEFAULT nextval('public.incidents_id_seq'::regclass);


--
-- Name: invitations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations ALTER COLUMN id SET DEFAULT nextval('public.invitations_id_seq'::regclass);


--
-- Name: maintenance_window_checks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.maintenance_window_checks ALTER COLUMN id SET DEFAULT nextval('public.maintenance_window_checks_id_seq'::regclass);


--
-- Name: maintenance_windows id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.maintenance_windows ALTER COLUMN id SET DEFAULT nextval('public.maintenance_windows_id_seq'::regclass);


--
-- Name: memberships id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships ALTER COLUMN id SET DEFAULT nextval('public.memberships_id_seq'::regclass);


--
-- Name: report_deliveries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_deliveries ALTER COLUMN id SET DEFAULT nextval('public.report_deliveries_id_seq'::regclass);


--
-- Name: sla_policies id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sla_policies ALTER COLUMN id SET DEFAULT nextval('public.sla_policies_id_seq'::regclass);


--
-- Name: sla_policy_groups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sla_policy_groups ALTER COLUMN id SET DEFAULT nextval('public.sla_policy_groups_id_seq'::regclass);


--
-- Name: status_page_checks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_checks ALTER COLUMN id SET DEFAULT nextval('public.status_page_checks_id_seq'::regclass);


--
-- Name: status_page_notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_notifications ALTER COLUMN id SET DEFAULT nextval('public.status_page_notifications_id_seq'::regclass);


--
-- Name: status_page_subscribers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_subscribers ALTER COLUMN id SET DEFAULT nextval('public.status_page_subscribers_id_seq'::regclass);


--
-- Name: status_pages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_pages ALTER COLUMN id SET DEFAULT nextval('public.status_pages_id_seq'::regclass);


--
-- Name: taggings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.taggings ALTER COLUMN id SET DEFAULT nextval('public.taggings_id_seq'::regclass);


--
-- Name: tags id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags ALTER COLUMN id SET DEFAULT nextval('public.tags_id_seq'::regclass);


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
-- Name: active_storage_attachments active_storage_attachments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT active_storage_attachments_pkey PRIMARY KEY (id);


--
-- Name: active_storage_blobs active_storage_blobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT active_storage_blobs_pkey PRIMARY KEY (id);


--
-- Name: active_storage_variant_records active_storage_variant_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT active_storage_variant_records_pkey PRIMARY KEY (id);


--
-- Name: admin_users admin_users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.admin_users
    ADD CONSTRAINT admin_users_pkey PRIMARY KEY (id);


--
-- Name: alert_channels alert_channels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_channels
    ADD CONSTRAINT alert_channels_pkey PRIMARY KEY (id);


--
-- Name: alert_deliveries alert_deliveries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_deliveries
    ADD CONSTRAINT alert_deliveries_pkey PRIMARY KEY (id);


--
-- Name: alert_storms alert_storms_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_storms
    ADD CONSTRAINT alert_storms_pkey PRIMARY KEY (id);


--
-- Name: api_keys api_keys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT api_keys_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: check_alert_channels check_alert_channels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_alert_channels
    ADD CONSTRAINT check_alert_channels_pkey PRIMARY KEY (id);


--
-- Name: check_groups check_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_groups
    ADD CONSTRAINT check_groups_pkey PRIMARY KEY (id);


--
-- Name: check_maintenances check_maintenances_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_maintenances
    ADD CONSTRAINT check_maintenances_pkey PRIMARY KEY (id);


--
-- Name: check_pauses check_pauses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_pauses
    ADD CONSTRAINT check_pauses_pkey PRIMARY KEY (id);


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
-- Name: deletion_requests deletion_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deletion_requests
    ADD CONSTRAINT deletion_requests_pkey PRIMARY KEY (id);


--
-- Name: expiry_reminders expiry_reminders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.expiry_reminders
    ADD CONSTRAINT expiry_reminders_pkey PRIMARY KEY (id);


--
-- Name: incident_events incident_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_events
    ADD CONSTRAINT incident_events_pkey PRIMARY KEY (id);


--
-- Name: incidents incidents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidents
    ADD CONSTRAINT incidents_pkey PRIMARY KEY (id);


--
-- Name: invitations invitations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_pkey PRIMARY KEY (id);


--
-- Name: maintenance_window_checks maintenance_window_checks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.maintenance_window_checks
    ADD CONSTRAINT maintenance_window_checks_pkey PRIMARY KEY (id);


--
-- Name: maintenance_windows maintenance_windows_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.maintenance_windows
    ADD CONSTRAINT maintenance_windows_pkey PRIMARY KEY (id);


--
-- Name: memberships memberships_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT memberships_pkey PRIMARY KEY (id);


--
-- Name: report_deliveries report_deliveries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_deliveries
    ADD CONSTRAINT report_deliveries_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sla_policies sla_policies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sla_policies
    ADD CONSTRAINT sla_policies_pkey PRIMARY KEY (id);


--
-- Name: sla_policy_groups sla_policy_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sla_policy_groups
    ADD CONSTRAINT sla_policy_groups_pkey PRIMARY KEY (id);


--
-- Name: status_page_checks status_page_checks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_checks
    ADD CONSTRAINT status_page_checks_pkey PRIMARY KEY (id);


--
-- Name: status_page_notifications status_page_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_notifications
    ADD CONSTRAINT status_page_notifications_pkey PRIMARY KEY (id);


--
-- Name: status_page_subscribers status_page_subscribers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_subscribers
    ADD CONSTRAINT status_page_subscribers_pkey PRIMARY KEY (id);


--
-- Name: status_pages status_pages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_pages
    ADD CONSTRAINT status_pages_pkey PRIMARY KEY (id);


--
-- Name: taggings taggings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.taggings
    ADD CONSTRAINT taggings_pkey PRIMARY KEY (id);


--
-- Name: tags tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_pkey PRIMARY KEY (id);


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
-- Name: idx_on_maintenance_window_id_check_id_ac834d4f64; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_maintenance_window_id_check_id_ac834d4f64 ON public.maintenance_window_checks USING btree (maintenance_window_id, check_id);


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
-- Name: index_active_storage_attachments_on_blob_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_storage_attachments_on_blob_id ON public.active_storage_attachments USING btree (blob_id);


--
-- Name: index_active_storage_attachments_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_attachments_uniqueness ON public.active_storage_attachments USING btree (record_type, record_id, name, blob_id);


--
-- Name: index_active_storage_blobs_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_blobs_on_key ON public.active_storage_blobs USING btree (key);


--
-- Name: index_active_storage_variant_records_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_variant_records_uniqueness ON public.active_storage_variant_records USING btree (blob_id, variation_digest);


--
-- Name: index_admin_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_admin_users_on_email ON public.admin_users USING btree (email);


--
-- Name: index_admin_users_on_reset_password_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_admin_users_on_reset_password_token ON public.admin_users USING btree (reset_password_token);


--
-- Name: index_alert_channels_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_alert_channels_on_account_id ON public.alert_channels USING btree (account_id);


--
-- Name: index_alert_channels_on_link_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_alert_channels_on_link_code ON public.alert_channels USING btree (link_code) WHERE (link_code IS NOT NULL);


--
-- Name: index_alert_channels_one_email_per_membership; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_alert_channels_one_email_per_membership ON public.alert_channels USING btree (membership_id) WHERE ((kind)::text = 'email'::text);


--
-- Name: index_alert_deliveries_on_account_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_alert_deliveries_on_account_id_and_created_at ON public.alert_deliveries USING btree (account_id, created_at DESC);


--
-- Name: index_alert_deliveries_on_alert_channel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_alert_deliveries_on_alert_channel_id ON public.alert_deliveries USING btree (alert_channel_id);


--
-- Name: index_alert_deliveries_on_expiry_reminder_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_alert_deliveries_on_expiry_reminder_id ON public.alert_deliveries USING btree (expiry_reminder_id);


--
-- Name: index_alert_deliveries_reminder_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_alert_deliveries_reminder_uniqueness ON public.alert_deliveries USING btree (expiry_reminder_id, alert_channel_id) WHERE (expiry_reminder_id IS NOT NULL);


--
-- Name: index_alert_deliveries_storm_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_alert_deliveries_storm_uniqueness ON public.alert_deliveries USING btree (alert_storm_id, alert_channel_id, event) WHERE (alert_storm_id IS NOT NULL);


--
-- Name: index_alert_deliveries_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_alert_deliveries_uniqueness ON public.alert_deliveries USING btree (incident_id, alert_channel_id, event, sequence);


--
-- Name: index_alert_storms_on_account_id_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_alert_storms_on_account_id_and_started_at ON public.alert_storms USING btree (account_id, started_at);


--
-- Name: index_alert_storms_one_active; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_alert_storms_one_active ON public.alert_storms USING btree (account_id) WHERE (ended_at IS NULL);


--
-- Name: index_api_keys_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_api_keys_on_account_id ON public.api_keys USING btree (account_id);


--
-- Name: index_api_keys_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_api_keys_on_created_by_id ON public.api_keys USING btree (created_by_id);


--
-- Name: index_api_keys_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_api_keys_on_token_digest ON public.api_keys USING btree (token_digest);


--
-- Name: index_check_alert_channels_on_alert_channel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_alert_channels_on_alert_channel_id ON public.check_alert_channels USING btree (alert_channel_id);


--
-- Name: index_check_alert_channels_on_check_id_and_alert_channel_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_check_alert_channels_on_check_id_and_alert_channel_id ON public.check_alert_channels USING btree (check_id, alert_channel_id);


--
-- Name: index_check_groups_on_account_and_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_check_groups_on_account_and_lower_name ON public.check_groups USING btree (account_id, lower((name)::text));


--
-- Name: index_check_maintenances_on_check_id_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_maintenances_on_check_id_and_started_at ON public.check_maintenances USING btree (check_id, started_at);


--
-- Name: index_check_maintenances_on_maintenance_window_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_maintenances_on_maintenance_window_id ON public.check_maintenances USING btree (maintenance_window_id);


--
-- Name: index_check_maintenances_one_open; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_check_maintenances_one_open ON public.check_maintenances USING btree (check_id) WHERE (ended_at IS NULL);


--
-- Name: index_check_pauses_on_check_id_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_check_pauses_on_check_id_and_started_at ON public.check_pauses USING btree (check_id, started_at);


--
-- Name: index_check_pauses_one_open_per_check; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_check_pauses_one_open_per_check ON public.check_pauses USING btree (check_id) WHERE (ended_at IS NULL);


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
-- Name: index_checks_on_check_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_checks_on_check_group_id ON public.checks USING btree (check_group_id);


--
-- Name: index_checks_on_heartbeat_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_checks_on_heartbeat_token ON public.checks USING btree (heartbeat_token) WHERE (heartbeat_token IS NOT NULL);


--
-- Name: index_checks_on_next_check_at_active; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_checks_on_next_check_at_active ON public.checks USING btree (next_check_at) WHERE ((status)::text <> ALL (ARRAY[('paused'::character varying)::text, ('maintenance'::character varying)::text]));


--
-- Name: index_checks_on_search; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_checks_on_search ON public.checks USING gin ((((lower((name)::text) || ' '::text) || lower((target)::text))) public.gin_trgm_ops);


--
-- Name: index_checks_on_search_null_safe; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_checks_on_search_null_safe ON public.checks USING gin ((((lower((name)::text) || ' '::text) || lower((COALESCE(target, ''::character varying))::text))) public.gin_trgm_ops);


--
-- Name: index_deletion_requests_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_deletion_requests_on_account_id ON public.deletion_requests USING btree (account_id);


--
-- Name: index_deletion_requests_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_deletion_requests_on_token_digest ON public.deletion_requests USING btree (token_digest);


--
-- Name: index_deletion_requests_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_deletion_requests_on_user_id ON public.deletion_requests USING btree (user_id);


--
-- Name: index_expiry_reminders_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_expiry_reminders_on_account_id ON public.expiry_reminders USING btree (account_id);


--
-- Name: index_expiry_reminders_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_expiry_reminders_uniqueness ON public.expiry_reminders USING btree (check_id, kind, expires_at, days_before);


--
-- Name: index_incident_events_on_incident_id_and_occurred_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_incident_events_on_incident_id_and_occurred_at ON public.incident_events USING btree (incident_id, occurred_at DESC);


--
-- Name: index_incidents_on_account_id_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_incidents_on_account_id_and_started_at ON public.incidents USING btree (account_id, started_at DESC);


--
-- Name: index_incidents_on_alert_storm_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_incidents_on_alert_storm_id ON public.incidents USING btree (alert_storm_id);


--
-- Name: index_incidents_on_check_id_and_started_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_incidents_on_check_id_and_started_at ON public.incidents USING btree (check_id, started_at DESC);


--
-- Name: index_incidents_one_open_per_check; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_incidents_one_open_per_check ON public.incidents USING btree (check_id) WHERE (resolved_at IS NULL);


--
-- Name: index_invitations_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invitations_on_account_id ON public.invitations USING btree (account_id);


--
-- Name: index_invitations_on_invited_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invitations_on_invited_by_id ON public.invitations USING btree (invited_by_id);


--
-- Name: index_invitations_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_invitations_on_token_digest ON public.invitations USING btree (token_digest);


--
-- Name: index_invitations_one_open_per_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_invitations_one_open_per_email ON public.invitations USING btree (account_id, email) WHERE ((accepted_at IS NULL) AND (revoked_at IS NULL));


--
-- Name: index_maintenance_window_checks_on_check_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_maintenance_window_checks_on_check_id ON public.maintenance_window_checks USING btree (check_id);


--
-- Name: index_maintenance_windows_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_maintenance_windows_on_account_id ON public.maintenance_windows USING btree (account_id);


--
-- Name: index_memberships_on_account_id_and_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_memberships_on_account_id_and_user_id ON public.memberships USING btree (account_id, user_id);


--
-- Name: index_memberships_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_memberships_on_user_id ON public.memberships USING btree (user_id);


--
-- Name: index_report_deliveries_on_account_id_and_month; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_report_deliveries_on_account_id_and_month ON public.report_deliveries USING btree (account_id, month);


--
-- Name: index_sla_policies_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sla_policies_on_account_id ON public.sla_policies USING btree (account_id);


--
-- Name: index_sla_policy_groups_on_check_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sla_policy_groups_on_check_group_id ON public.sla_policy_groups USING btree (check_group_id);


--
-- Name: index_sla_policy_groups_on_sla_policy_id_and_check_group_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_sla_policy_groups_on_sla_policy_id_and_check_group_id ON public.sla_policy_groups USING btree (sla_policy_id, check_group_id);


--
-- Name: index_status_page_checks_on_check_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_status_page_checks_on_check_id ON public.status_page_checks USING btree (check_id);


--
-- Name: index_status_page_checks_on_status_page_id_and_check_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_status_page_checks_on_status_page_id_and_check_id ON public.status_page_checks USING btree (status_page_id, check_id);


--
-- Name: index_status_page_checks_on_status_page_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_status_page_checks_on_status_page_id_and_position ON public.status_page_checks USING btree (status_page_id, "position");


--
-- Name: index_status_page_notifications_on_incident_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_status_page_notifications_on_incident_id ON public.status_page_notifications USING btree (incident_id);


--
-- Name: index_status_page_notifications_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_status_page_notifications_unique ON public.status_page_notifications USING btree (status_page_id, incident_id, event);


--
-- Name: index_status_page_subscribers_on_status_page_id_and_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_status_page_subscribers_on_status_page_id_and_email ON public.status_page_subscribers USING btree (status_page_id, email);


--
-- Name: index_status_page_subscribers_on_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_status_page_subscribers_on_token ON public.status_page_subscribers USING btree (token);


--
-- Name: index_status_pages_on_account_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_status_pages_on_account_id ON public.status_pages USING btree (account_id);


--
-- Name: index_status_pages_on_lower_custom_domain; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_status_pages_on_lower_custom_domain ON public.status_pages USING btree (lower((custom_domain)::text)) WHERE (custom_domain IS NOT NULL);


--
-- Name: index_status_pages_on_lower_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_status_pages_on_lower_slug ON public.status_pages USING btree (lower((slug)::text));


--
-- Name: index_taggings_on_check_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_taggings_on_check_id ON public.taggings USING btree (check_id);


--
-- Name: index_taggings_on_tag_id_and_check_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_taggings_on_tag_id_and_check_id ON public.taggings USING btree (tag_id, check_id);


--
-- Name: index_tags_on_account_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_tags_on_account_id_and_name ON public.tags USING btree (account_id, name);


--
-- Name: index_users_on_confirmation_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_confirmation_token ON public.users USING btree (confirmation_token);


--
-- Name: index_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email ON public.users USING btree (email);


--
-- Name: index_users_on_report_unsubscribe_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_report_unsubscribe_token ON public.users USING btree (report_unsubscribe_token);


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
-- Name: sla_policy_groups fk_rails_00df6404cb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sla_policy_groups
    ADD CONSTRAINT fk_rails_00df6404cb FOREIGN KEY (check_group_id) REFERENCES public.check_groups(id) ON DELETE CASCADE;


--
-- Name: checks fk_rails_098d08af79; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checks
    ADD CONSTRAINT fk_rails_098d08af79 FOREIGN KEY (check_group_id) REFERENCES public.check_groups(id) ON DELETE SET NULL;


--
-- Name: deletion_requests fk_rails_0aa4839f87; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deletion_requests
    ADD CONSTRAINT fk_rails_0aa4839f87 FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: taggings fk_rails_112b85f40e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.taggings
    ADD CONSTRAINT fk_rails_112b85f40e FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: check_stats_hourly fk_rails_1180bd3d67; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_hourly
    ADD CONSTRAINT fk_rails_1180bd3d67 FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: sla_policies fk_rails_14869e09e6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sla_policies
    ADD CONSTRAINT fk_rails_14869e09e6 FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: status_page_checks fk_rails_171522b72c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_checks
    ADD CONSTRAINT fk_rails_171522b72c FOREIGN KEY (status_page_id) REFERENCES public.status_pages(id) ON DELETE CASCADE;


--
-- Name: incidents fk_rails_18e68b9a35; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidents
    ADD CONSTRAINT fk_rails_18e68b9a35 FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: alert_channels fk_rails_1b91265fc1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_channels
    ADD CONSTRAINT fk_rails_1b91265fc1 FOREIGN KEY (membership_id) REFERENCES public.memberships(id) ON DELETE CASCADE;


--
-- Name: sla_policy_groups fk_rails_1eeaf4a8f1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sla_policy_groups
    ADD CONSTRAINT fk_rails_1eeaf4a8f1 FOREIGN KEY (sla_policy_id) REFERENCES public.sla_policies(id) ON DELETE CASCADE;


--
-- Name: status_page_subscribers fk_rails_2067d7511b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_subscribers
    ADD CONSTRAINT fk_rails_2067d7511b FOREIGN KEY (status_page_id) REFERENCES public.status_pages(id) ON DELETE CASCADE;


--
-- Name: alert_deliveries fk_rails_20b5598dca; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_deliveries
    ADD CONSTRAINT fk_rails_20b5598dca FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: alert_storms fk_rails_257e4dee6b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_storms
    ADD CONSTRAINT fk_rails_257e4dee6b FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: deletion_requests fk_rails_28b33001c7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deletion_requests
    ADD CONSTRAINT fk_rails_28b33001c7 FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: maintenance_window_checks fk_rails_2f57b238a1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.maintenance_window_checks
    ADD CONSTRAINT fk_rails_2f57b238a1 FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: incidents fk_rails_3097672f6f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidents
    ADD CONSTRAINT fk_rails_3097672f6f FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: checks fk_rails_36fd524c62; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checks
    ADD CONSTRAINT fk_rails_36fd524c62 FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- Name: status_page_checks fk_rails_3b3a9a4ece; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_checks
    ADD CONSTRAINT fk_rails_3b3a9a4ece FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: status_page_notifications fk_rails_3eca89892c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_notifications
    ADD CONSTRAINT fk_rails_3eca89892c FOREIGN KEY (incident_id) REFERENCES public.incidents(id) ON DELETE CASCADE;


--
-- Name: expiry_reminders fk_rails_4b5e90755a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.expiry_reminders
    ADD CONSTRAINT fk_rails_4b5e90755a FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: check_stats_daily fk_rails_50494167b2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_stats_daily
    ADD CONSTRAINT fk_rails_50494167b2 FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: check_maintenances fk_rails_57d7983b6e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_maintenances
    ADD CONSTRAINT fk_rails_57d7983b6e FOREIGN KEY (maintenance_window_id) REFERENCES public.maintenance_windows(id) ON DELETE SET NULL;


--
-- Name: check_pauses fk_rails_651947ac7b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_pauses
    ADD CONSTRAINT fk_rails_651947ac7b FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: check_maintenances fk_rails_6d3d84518e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_maintenances
    ADD CONSTRAINT fk_rails_6d3d84518e FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: check_alert_channels fk_rails_73aae1b5ec; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_alert_channels
    ADD CONSTRAINT fk_rails_73aae1b5ec FOREIGN KEY (alert_channel_id) REFERENCES public.alert_channels(id) ON DELETE CASCADE;


--
-- Name: status_pages fk_rails_79d35c715e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_pages
    ADD CONSTRAINT fk_rails_79d35c715e FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: tags fk_rails_86647bc40a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT fk_rails_86647bc40a FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: alert_deliveries fk_rails_89a37c9be7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_deliveries
    ADD CONSTRAINT fk_rails_89a37c9be7 FOREIGN KEY (alert_channel_id) REFERENCES public.alert_channels(id) ON DELETE CASCADE;


--
-- Name: report_deliveries fk_rails_8af78389fe; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_deliveries
    ADD CONSTRAINT fk_rails_8af78389fe FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: check_alert_channels fk_rails_9540bb3776; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_alert_channels
    ADD CONSTRAINT fk_rails_9540bb3776 FOREIGN KEY (check_id) REFERENCES public.checks(id) ON DELETE CASCADE;


--
-- Name: check_groups fk_rails_9549a869ee; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.check_groups
    ADD CONSTRAINT fk_rails_9549a869ee FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: memberships fk_rails_99326fb65d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT fk_rails_99326fb65d FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: active_storage_variant_records fk_rails_993965df05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_993965df05 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: alert_deliveries fk_rails_9bab45662d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_deliveries
    ADD CONSTRAINT fk_rails_9bab45662d FOREIGN KEY (incident_id) REFERENCES public.incidents(id) ON DELETE CASCADE;


--
-- Name: taggings fk_rails_9fcd2e236b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.taggings
    ADD CONSTRAINT fk_rails_9fcd2e236b FOREIGN KEY (tag_id) REFERENCES public.tags(id) ON DELETE CASCADE;


--
-- Name: maintenance_window_checks fk_rails_afa39e3194; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.maintenance_window_checks
    ADD CONSTRAINT fk_rails_afa39e3194 FOREIGN KEY (maintenance_window_id) REFERENCES public.maintenance_windows(id) ON DELETE CASCADE;


--
-- Name: incidents fk_rails_afc6fa85b9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incidents
    ADD CONSTRAINT fk_rails_afc6fa85b9 FOREIGN KEY (alert_storm_id) REFERENCES public.alert_storms(id) ON DELETE SET NULL;


--
-- Name: alert_deliveries fk_rails_b8ee594a20; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_deliveries
    ADD CONSTRAINT fk_rails_b8ee594a20 FOREIGN KEY (alert_storm_id) REFERENCES public.alert_storms(id) ON DELETE CASCADE;


--
-- Name: status_page_notifications fk_rails_b9d462012b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.status_page_notifications
    ADD CONSTRAINT fk_rails_b9d462012b FOREIGN KEY (status_page_id) REFERENCES public.status_pages(id) ON DELETE CASCADE;


--
-- Name: alert_deliveries fk_rails_ba56bd61d3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_deliveries
    ADD CONSTRAINT fk_rails_ba56bd61d3 FOREIGN KEY (expiry_reminder_id) REFERENCES public.expiry_reminders(id) ON DELETE CASCADE;


--
-- Name: active_storage_attachments fk_rails_c3b3935057; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_c3b3935057 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: alert_channels fk_rails_c43633ad91; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alert_channels
    ADD CONSTRAINT fk_rails_c43633ad91 FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: expiry_reminders fk_rails_ccdbaadabb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.expiry_reminders
    ADD CONSTRAINT fk_rails_ccdbaadabb FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: invitations fk_rails_d799c974a1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT fk_rails_d799c974a1 FOREIGN KEY (invited_by_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: maintenance_windows fk_rails_e079ee05fd; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.maintenance_windows
    ADD CONSTRAINT fk_rails_e079ee05fd FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: memberships fk_rails_edbc202c67; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.memberships
    ADD CONSTRAINT fk_rails_edbc202c67 FOREIGN KEY (account_id) REFERENCES public.accounts(id);


--
-- Name: invitations fk_rails_efd7f68691; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT fk_rails_efd7f68691 FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: api_keys fk_rails_f435faf77d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT fk_rails_f435faf77d FOREIGN KEY (created_by_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: api_keys fk_rails_f4470e16d5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.api_keys
    ADD CONSTRAINT fk_rails_f4470e16d5 FOREIGN KEY (account_id) REFERENCES public.accounts(id) ON DELETE CASCADE;


--
-- Name: incident_events fk_rails_fefada5c31; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.incident_events
    ADD CONSTRAINT fk_rails_fefada5c31 FOREIGN KEY (incident_id) REFERENCES public.incidents(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261210200630'),
('20261210200629'),
('20261210200628'),
('20261210200627'),
('20261210200626'),
('20261210200625'),
('20261210200624'),
('20261210200623'),
('20261210200622'),
('20261210200621'),
('20261210200620'),
('20261210200619'),
('20261210200618'),
('20261210200617'),
('20261210200616'),
('20261210200615'),
('20261210200614'),
('20261210200613'),
('20261210200612'),
('20261210200611'),
('20261210200610'),
('20261210200609'),
('20261210200608'),
('20261210200607'),
('20261210200606'),
('20261210200605'),
('20261210200604'),
('20261210200603'),
('20261210200602'),
('20261210200601'),
('20261210200511'),
('20261210200510'),
('20261210200509'),
('20261210200508'),
('20261210200507'),
('20261210200506'),
('20261210200505'),
('20261210200504'),
('20261210200503'),
('20261210200502'),
('20261210200501'),
('20261210200402'),
('20261210200401'),
('20261210200302'),
('20261210200301'),
('20261210200201'),
('20261210200109'),
('20261210200108'),
('20261210200107'),
('20261210200106'),
('20261210200105'),
('20261210200104'),
('20261210200103'),
('20261210200102'),
('20261210200101'),
('20261210200004'),
('20261210200003'),
('20261210200002'),
('20261210200001'),
('20261210100003'),
('20261210100002'),
('20261210100001'),
('20261209160003'),
('20261209160002'),
('20261209160001'),
('20261209150002'),
('20261209150001'),
('20261209140003'),
('20261209140002'),
('20261209140001'),
('20261209130001'),
('20261209120003'),
('20261209120002'),
('20261209120001'),
('20261207113642'),
('20261207113641');

