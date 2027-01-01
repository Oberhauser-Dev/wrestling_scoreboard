--
-- PostgreSQL database dump
--

\restrict rj1KlYFjAnYrUl3CtmhssGGgJGmfLnhJTSwPwKHWgd75eX8RAutUsby113hsOWi

-- Dumped from database version 17.6
-- Dumped by pg_dump version 17.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: wrestling
--

CREATE SCHEMA public;


ALTER SCHEMA public OWNER TO wrestling;

--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: wrestling
--

COMMENT ON SCHEMA public IS 'standard public schema';


--
-- Name: api_provider; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.api_provider AS ENUM (
    'deNwRingenApi',
    'deByRingenApi'
);


ALTER TYPE public.api_provider OWNER TO wrestling;

--
-- Name: bout_action_type; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.bout_action_type AS ENUM (
    'points',
    'passivity',
    'verbal',
    'caution',
    'dismissal',
    'legFoul'
);


ALTER TYPE public.bout_action_type OWNER TO wrestling;

--
-- Name: bout_result; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.bout_result AS ENUM (
    'vfa',
    'vin',
    'vca',
    'vsu',
    'vpo',
    'vfo',
    'vfw',
    'dsq',
    'bothDsq',
    'bothVfo',
    'bothVfw',
    'bothVin'
);


ALTER TYPE public.bout_result OWNER TO wrestling;

--
-- Name: bout_role; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.bout_role AS ENUM (
    'red',
    'blue'
);


ALTER TYPE public.bout_role OWNER TO wrestling;

--
-- Name: competition_system; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.competition_system AS ENUM (
    'singleElimination',
    'doubleElimination',
    'nordic',
    'twoPools',
    'nordicDoubleElimination',
    'bestOfThree',
    'finals'
);


ALTER TYPE public.competition_system OWNER TO wrestling;

--
-- Name: contestant_status; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.contestant_status AS ENUM (
    'eliminated',
    'disqualified',
    'injured'
);


ALTER TYPE public.contestant_status OWNER TO wrestling;

--
-- Name: gender; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.gender AS ENUM (
    'male',
    'female',
    'other'
);


ALTER TYPE public.gender OWNER TO wrestling;

--
-- Name: lineup_role; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.lineup_role AS ENUM (
    'leader',
    'coach'
);


ALTER TYPE public.lineup_role OWNER TO wrestling;

--
-- Name: person_role; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.person_role AS ENUM (
    'referee',
    'transcriptWriter',
    'timeKeeper',
    'steward',
    'matChairman',
    'judge',
    'paramedic'
);


ALTER TYPE public.person_role OWNER TO wrestling;

--
-- Name: report_provider; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.report_provider AS ENUM (
    'deNwRdb274'
);


ALTER TYPE public.report_provider OWNER TO wrestling;

--
-- Name: round_type; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.round_type AS ENUM (
    'qualification',
    'elimination',
    'repechage',
    'semiFinals',
    'finals'
);


ALTER TYPE public.round_type OWNER TO wrestling;

--
-- Name: user_privilege; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.user_privilege AS ENUM (
    'none',
    'read',
    'write',
    'admin'
);


ALTER TYPE public.user_privilege OWNER TO wrestling;

--
-- Name: weight_unit; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.weight_unit AS ENUM (
    'pound',
    'kilogram'
);


ALTER TYPE public.weight_unit OWNER TO wrestling;

--
-- Name: wrestling_style; Type: TYPE; Schema: public; Owner: wrestling
--

CREATE TYPE public.wrestling_style AS ENUM (
    'free',
    'greco'
);


ALTER TYPE public.wrestling_style OWNER TO wrestling;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: age_category; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.age_category (
    id integer NOT NULL,
    org_sync_id character varying(127),
    organization_id integer,
    name character varying(127) NOT NULL,
    min_age smallint,
    max_age smallint
);


ALTER TABLE public.age_category OWNER TO wrestling;

--
-- Name: age_category_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.age_category_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.age_category_id_seq OWNER TO wrestling;

--
-- Name: age_category_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.age_category_id_seq OWNED BY public.age_category.id;


--
-- Name: api_metadata; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.api_metadata (
    entity_id integer NOT NULL,
    entity_type character varying NOT NULL,
    last_import timestamp with time zone
);


ALTER TABLE public.api_metadata OWNER TO wrestling;

--
-- Name: athlete_bout_state; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.athlete_bout_state (
    id integer NOT NULL,
    classification_points smallint,
    membership_id integer NOT NULL,
    activity_time_millis integer,
    injury_time_millis integer,
    is_injury_time_running boolean DEFAULT false NOT NULL,
    bleeding_injury_time_millis integer,
    is_bleeding_injury_time_running boolean DEFAULT false NOT NULL
);


ALTER TABLE public.athlete_bout_state OWNER TO wrestling;

--
-- Name: bout; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.bout (
    id integer NOT NULL,
    red_id integer,
    blue_id integer,
    winner_role public.bout_role,
    bout_result public.bout_result,
    duration_millis integer,
    org_sync_id character varying(127),
    organization_id integer,
    comment text,
    is_running boolean DEFAULT false NOT NULL
);


ALTER TABLE public.bout OWNER TO wrestling;

--
-- Name: bout_action; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.bout_action (
    id integer NOT NULL,
    duration_millis integer NOT NULL,
    point_count smallint,
    action_type public.bout_action_type NOT NULL,
    bout_role public.bout_role NOT NULL,
    bout_id integer NOT NULL
);


ALTER TABLE public.bout_action OWNER TO wrestling;

--
-- Name: bout_action_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.bout_action_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.bout_action_id_seq OWNER TO wrestling;

--
-- Name: bout_action_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.bout_action_id_seq OWNED BY public.bout_action.id;


--
-- Name: bout_config; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.bout_config (
    id integer NOT NULL,
    period_duration_secs integer,
    break_duration_secs integer,
    activity_duration_secs integer,
    injury_duration_secs integer,
    period_count smallint,
    bleeding_injury_duration_secs integer
);


ALTER TABLE public.bout_config OWNER TO wrestling;

--
-- Name: bout_config_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.bout_config_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.bout_config_id_seq OWNER TO wrestling;

--
-- Name: bout_config_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.bout_config_id_seq OWNED BY public.bout_config.id;


--
-- Name: bout_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.bout_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.bout_id_seq OWNER TO wrestling;

--
-- Name: bout_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.bout_id_seq OWNED BY public.bout.id;


--
-- Name: bout_result_rule; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.bout_result_rule (
    id integer NOT NULL,
    bout_config_id integer NOT NULL,
    bout_result public.bout_result NOT NULL,
    winner_technical_points smallint,
    loser_technical_points smallint,
    technical_points_difference smallint,
    winner_classification_points smallint NOT NULL,
    loser_classification_points smallint NOT NULL,
    style public.wrestling_style
);


ALTER TABLE public.bout_result_rule OWNER TO wrestling;

--
-- Name: bout_result_rule_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.bout_result_rule_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.bout_result_rule_id_seq OWNER TO wrestling;

--
-- Name: bout_result_rule_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.bout_result_rule_id_seq OWNED BY public.bout_result_rule.id;


--
-- Name: club; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.club (
    id integer NOT NULL,
    no character varying(8),
    name character varying(255) NOT NULL,
    organization_id integer NOT NULL,
    org_sync_id character varying(127),
    image_uri text
);


ALTER TABLE public.club OWNER TO wrestling;

--
-- Name: club_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.club_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.club_id_seq OWNER TO wrestling;

--
-- Name: club_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.club_id_seq OWNED BY public.club.id;


--
-- Name: wrestling_event; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.wrestling_event (
    id integer NOT NULL,
    date timestamp with time zone,
    location character varying(100),
    visitors_count integer,
    comment text,
    no character varying(16),
    organization_id integer,
    org_sync_id character varying(127),
    end_date timestamp with time zone
);


ALTER TABLE public.wrestling_event OWNER TO wrestling;

--
-- Name: competition; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition (
    name character varying(127),
    bout_config_id integer NOT NULL,
    mat_count smallint DEFAULT 0 NOT NULL,
    max_ranking smallint DEFAULT 10 NOT NULL
)
INHERITS (public.wrestling_event);


ALTER TABLE public.competition OWNER TO wrestling;

--
-- Name: competition_age_category; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_age_category (
    id integer NOT NULL,
    age_category_id integer NOT NULL,
    competition_id integer NOT NULL,
    pos integer DEFAULT 0 NOT NULL,
    skipped_cycles smallint[] DEFAULT ARRAY[]::smallint[] NOT NULL
);


ALTER TABLE public.competition_age_category OWNER TO wrestling;

--
-- Name: competition_age_category_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_age_category_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_age_category_id_seq OWNER TO wrestling;

--
-- Name: competition_age_category_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_age_category_id_seq OWNED BY public.competition_age_category.id;


--
-- Name: competition_bout; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_bout (
    id integer NOT NULL,
    competition_id integer NOT NULL,
    bout_id integer,
    pos integer DEFAULT 0 NOT NULL,
    mat smallint,
    round smallint,
    weight_category_id integer,
    round_type public.round_type DEFAULT 'qualification'::public.round_type NOT NULL,
    rank smallint,
    phase_pos integer DEFAULT 0 NOT NULL
);


ALTER TABLE public.competition_bout OWNER TO wrestling;

--
-- Name: competition_bout_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_bout_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_bout_id_seq OWNER TO wrestling;

--
-- Name: competition_bout_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_bout_id_seq OWNED BY public.competition_bout.id;


--
-- Name: competition_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_id_seq OWNER TO wrestling;

--
-- Name: competition_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_id_seq OWNED BY public.competition.id;


--
-- Name: competition_lineup; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_lineup (
    id integer NOT NULL,
    competition_id integer NOT NULL,
    club_id integer NOT NULL
);


ALTER TABLE public.competition_lineup OWNER TO wrestling;

--
-- Name: competition_lineup_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_lineup_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_lineup_id_seq OWNER TO wrestling;

--
-- Name: competition_lineup_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_lineup_id_seq OWNED BY public.competition_lineup.id;


--
-- Name: competition_lineup_membership; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_lineup_membership (
    id integer NOT NULL,
    competition_lineup_id integer NOT NULL,
    membership_id integer NOT NULL,
    lineup_role public.lineup_role NOT NULL
);


ALTER TABLE public.competition_lineup_membership OWNER TO wrestling;

--
-- Name: competition_lineup_membership_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_lineup_membership_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_lineup_membership_id_seq OWNER TO wrestling;

--
-- Name: competition_lineup_membership_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_lineup_membership_id_seq OWNED BY public.competition_lineup_membership.id;


--
-- Name: competition_participation; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_participation (
    id integer NOT NULL,
    competition_lineup_id integer NOT NULL,
    membership_id integer NOT NULL,
    weight_category_id integer,
    weight numeric(5,2),
    contestant_status public.contestant_status,
    pool_groups smallint[] DEFAULT ARRAY[]::smallint[] NOT NULL,
    pool_draw_numbers smallint[] DEFAULT ARRAY[]::smallint[] NOT NULL,
    eligibility_status_text character varying(100)
);


ALTER TABLE public.competition_participation OWNER TO wrestling;

--
-- Name: competition_participation_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_participation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_participation_id_seq OWNER TO wrestling;

--
-- Name: competition_participation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_participation_id_seq OWNED BY public.competition_participation.id;


--
-- Name: competition_person; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_person (
    id integer NOT NULL,
    competition_id integer NOT NULL,
    person_id integer NOT NULL,
    person_role public.person_role
);


ALTER TABLE public.competition_person OWNER TO wrestling;

--
-- Name: competition_system_affiliation; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_system_affiliation (
    id integer NOT NULL,
    competition_id integer NOT NULL,
    max_contestants integer
);


ALTER TABLE public.competition_system_affiliation OWNER TO wrestling;

--
-- Name: competition_system_affiliation_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_system_affiliation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_system_affiliation_id_seq OWNER TO wrestling;

--
-- Name: competition_system_affiliation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_system_affiliation_id_seq OWNED BY public.competition_system_affiliation.id;


--
-- Name: competition_system_phase; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_system_phase (
    id integer NOT NULL,
    competition_system_affiliation_id integer NOT NULL,
    competition_system public.competition_system NOT NULL,
    pool_group_count smallint DEFAULT 1 NOT NULL,
    cross_over boolean DEFAULT false NOT NULL,
    max_rank integer,
    pos integer DEFAULT 0 NOT NULL
);


ALTER TABLE public.competition_system_phase OWNER TO wrestling;

--
-- Name: competition_system_phase_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_system_phase_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_system_phase_id_seq OWNER TO wrestling;

--
-- Name: competition_system_phase_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_system_phase_id_seq OWNED BY public.competition_system_phase.id;


--
-- Name: competition_weight_category; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.competition_weight_category (
    id integer NOT NULL,
    org_sync_id character varying(127),
    organization_id integer,
    weight_class_id integer NOT NULL,
    competition_id integer NOT NULL,
    pos integer DEFAULT 0 NOT NULL,
    skipped_cycles smallint[] DEFAULT ARRAY[]::smallint[] NOT NULL,
    competition_age_category_id integer NOT NULL,
    competition_system_affiliation_id integer,
    paired_round_by_phase smallint[] DEFAULT ARRAY[]::smallint[] NOT NULL
);


ALTER TABLE public.competition_weight_category OWNER TO wrestling;

--
-- Name: competition_weight_category_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.competition_weight_category_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.competition_weight_category_id_seq OWNER TO wrestling;

--
-- Name: competition_weight_category_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.competition_weight_category_id_seq OWNED BY public.competition_weight_category.id;


--
-- Name: division; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.division (
    id integer NOT NULL,
    name character varying(127) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    bout_config_id integer NOT NULL,
    season_partitions integer DEFAULT 1 NOT NULL,
    parent_id integer,
    organization_id integer NOT NULL,
    org_sync_id character varying(127)
);


ALTER TABLE public.division OWNER TO wrestling;

--
-- Name: division_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.division_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.division_id_seq OWNER TO wrestling;

--
-- Name: division_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.division_id_seq OWNED BY public.division.id;


--
-- Name: division_weight_class; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.division_weight_class (
    id integer NOT NULL,
    division_id integer NOT NULL,
    weight_class_id integer NOT NULL,
    pos integer DEFAULT 0 NOT NULL,
    season_partition integer,
    org_sync_id character varying(127),
    organization_id integer
);


ALTER TABLE public.division_weight_class OWNER TO wrestling;

--
-- Name: division_weight_class_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.division_weight_class_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.division_weight_class_id_seq OWNER TO wrestling;

--
-- Name: division_weight_class_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.division_weight_class_id_seq OWNED BY public.division_weight_class.id;


--
-- Name: event_person_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.event_person_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.event_person_id_seq OWNER TO wrestling;

--
-- Name: event_person_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.event_person_id_seq OWNED BY public.competition_person.id;


--
-- Name: image; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.image (
    hash character varying(64) NOT NULL,
    mime_type character varying(127) NOT NULL,
    data bytea NOT NULL,
    file_name character varying(255),
    created_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.image OWNER TO wrestling;

--
-- Name: league; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.league (
    id integer NOT NULL,
    name character varying(127) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    division_id integer NOT NULL,
    org_sync_id character varying(127),
    organization_id integer,
    bout_days integer DEFAULT 14 NOT NULL
);


ALTER TABLE public.league OWNER TO wrestling;

--
-- Name: league_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.league_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.league_id_seq OWNER TO wrestling;

--
-- Name: league_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.league_id_seq OWNED BY public.league.id;


--
-- Name: league_team_participation; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.league_team_participation (
    id integer NOT NULL,
    league_id integer NOT NULL,
    team_id integer NOT NULL
);


ALTER TABLE public.league_team_participation OWNER TO wrestling;

--
-- Name: league_team_participation_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.league_team_participation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.league_team_participation_id_seq OWNER TO wrestling;

--
-- Name: league_team_participation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.league_team_participation_id_seq OWNED BY public.league_team_participation.id;


--
-- Name: league_weight_class; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.league_weight_class (
    id integer NOT NULL,
    league_id integer NOT NULL,
    weight_class_id integer NOT NULL,
    pos integer DEFAULT 0 NOT NULL,
    season_partition integer,
    org_sync_id character varying(127),
    organization_id integer
);


ALTER TABLE public.league_weight_class OWNER TO wrestling;

--
-- Name: league_weight_class_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.league_weight_class_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.league_weight_class_id_seq OWNER TO wrestling;

--
-- Name: league_weight_class_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.league_weight_class_id_seq OWNED BY public.league_weight_class.id;


--
-- Name: team_lineup; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team_lineup (
    id integer NOT NULL,
    team_id integer,
    classification_points integer
);


ALTER TABLE public.team_lineup OWNER TO wrestling;

--
-- Name: lineup_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.lineup_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lineup_id_seq OWNER TO wrestling;

--
-- Name: lineup_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.lineup_id_seq OWNED BY public.team_lineup.id;


--
-- Name: membership; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.membership (
    id integer NOT NULL,
    person_id integer NOT NULL,
    club_id integer NOT NULL,
    no character varying(55),
    org_sync_id character varying(127),
    organization_id integer
);


ALTER TABLE public.membership OWNER TO wrestling;

--
-- Name: membership_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.membership_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.membership_id_seq OWNER TO wrestling;

--
-- Name: membership_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.membership_id_seq OWNED BY public.membership.id;


--
-- Name: migration; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.migration (
    semver character varying(127) DEFAULT '0.0.0'::character varying NOT NULL,
    min_client_version character varying(127) DEFAULT '0.0.0'::character varying NOT NULL
);


ALTER TABLE public.migration OWNER TO wrestling;

--
-- Name: organization; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.organization (
    id integer NOT NULL,
    name character varying(255) NOT NULL,
    abbreviation character varying(64),
    parent_id integer,
    api_provider public.api_provider,
    report_provider public.report_provider,
    image_uri text
);


ALTER TABLE public.organization OWNER TO wrestling;

--
-- Name: organization_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.organization_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.organization_id_seq OWNER TO wrestling;

--
-- Name: organization_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.organization_id_seq OWNED BY public.organization.id;


--
-- Name: participant_state_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.participant_state_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.participant_state_id_seq OWNER TO wrestling;

--
-- Name: participant_state_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.participant_state_id_seq OWNED BY public.athlete_bout_state.id;


--
-- Name: team_lineup_participation; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team_lineup_participation (
    id integer NOT NULL,
    membership_id integer NOT NULL,
    lineup_id integer NOT NULL,
    weight_class_id integer,
    weight numeric(5,2),
    is_substitute boolean DEFAULT false NOT NULL,
    eligibility_status_text character varying(100)
);


ALTER TABLE public.team_lineup_participation OWNER TO wrestling;

--
-- Name: participation_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.participation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.participation_id_seq OWNER TO wrestling;

--
-- Name: participation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.participation_id_seq OWNED BY public.team_lineup_participation.id;


--
-- Name: person; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.person (
    id integer NOT NULL,
    prename character varying(100) NOT NULL,
    surname character varying(100) NOT NULL,
    birth_date date,
    gender public.gender,
    nationality character(3) DEFAULT NULL::bpchar,
    org_sync_id character varying(127),
    organization_id integer,
    image_uri text
);


ALTER TABLE public.person OWNER TO wrestling;

--
-- Name: person_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.person_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.person_id_seq OWNER TO wrestling;

--
-- Name: person_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.person_id_seq OWNED BY public.person.id;


--
-- Name: secured_user; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.secured_user (
    id integer NOT NULL,
    username character varying(127) NOT NULL,
    password_hash bytea NOT NULL,
    email character varying(127),
    person_id integer,
    salt character varying(127) NOT NULL,
    created_at date NOT NULL,
    is_email_verified boolean DEFAULT false NOT NULL,
    email_verification_code character varying,
    email_verification_code_expiration_date timestamp with time zone
);


ALTER TABLE public.secured_user OWNER TO wrestling;

--
-- Name: team; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    description character varying(255),
    org_sync_id character varying(127),
    organization_id integer
);


ALTER TABLE public.team OWNER TO wrestling;

--
-- Name: team_club_affiliation; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team_club_affiliation (
    id integer NOT NULL,
    team_id integer NOT NULL,
    club_id integer NOT NULL
);


ALTER TABLE public.team_club_affiliation OWNER TO wrestling;

--
-- Name: team_club_affiliation_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.team_club_affiliation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.team_club_affiliation_id_seq OWNER TO wrestling;

--
-- Name: team_club_affiliation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.team_club_affiliation_id_seq OWNED BY public.team_club_affiliation.id;


--
-- Name: team_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.team_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.team_id_seq OWNER TO wrestling;

--
-- Name: team_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.team_id_seq OWNED BY public.team.id;


--
-- Name: team_lineup_membership; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team_lineup_membership (
    id integer NOT NULL,
    lineup_id integer NOT NULL,
    membership_id integer NOT NULL,
    lineup_role public.lineup_role NOT NULL
);


ALTER TABLE public.team_lineup_membership OWNER TO wrestling;

--
-- Name: team_lineup_membership_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.team_lineup_membership_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.team_lineup_membership_id_seq OWNER TO wrestling;

--
-- Name: team_lineup_membership_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.team_lineup_membership_id_seq OWNED BY public.team_lineup_membership.id;


--
-- Name: team_match; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team_match (
    id integer,
    date timestamp with time zone,
    location character varying(100),
    visitors_count integer,
    comment text,
    home_id integer,
    guest_id integer,
    league_id integer,
    season_partition integer
)
INHERITS (public.wrestling_event);


ALTER TABLE public.team_match OWNER TO wrestling;

--
-- Name: team_match_bout; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team_match_bout (
    id integer NOT NULL,
    team_match_id integer NOT NULL,
    bout_id integer NOT NULL,
    pos integer DEFAULT 0 NOT NULL,
    org_sync_id character varying(127),
    organization_id integer,
    weight_class_id integer NOT NULL
);


ALTER TABLE public.team_match_bout OWNER TO wrestling;

--
-- Name: team_match_bout_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.team_match_bout_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.team_match_bout_id_seq OWNER TO wrestling;

--
-- Name: team_match_bout_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.team_match_bout_id_seq OWNED BY public.team_match_bout.id;


--
-- Name: team_match_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.team_match_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.team_match_id_seq OWNER TO wrestling;

--
-- Name: team_match_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.team_match_id_seq OWNED BY public.team_match.id;


--
-- Name: team_match_person; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.team_match_person (
    id integer NOT NULL,
    team_match_id integer NOT NULL,
    person_id integer NOT NULL,
    person_role public.person_role
);


ALTER TABLE public.team_match_person OWNER TO wrestling;

--
-- Name: team_match_person_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.team_match_person_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.team_match_person_id_seq OWNER TO wrestling;

--
-- Name: team_match_person_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.team_match_person_id_seq OWNED BY public.team_match_person.id;


--
-- Name: user_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.user_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_id_seq OWNER TO wrestling;

--
-- Name: user_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.user_id_seq OWNED BY public.secured_user.id;


--
-- Name: user_permission; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.user_permission (
    id integer NOT NULL,
    user_id integer NOT NULL,
    privilege public.user_privilege NOT NULL,
    is_global boolean DEFAULT false NOT NULL,
    organization_id integer,
    club_id integer,
    competition_id integer,
    team_match_id integer,
    CONSTRAINT user_permission_privilege_check CHECK ((privilege <> 'none'::public.user_privilege)),
    CONSTRAINT user_permission_scope_check CHECK ((num_nonnulls(organization_id, club_id, competition_id, team_match_id) =
CASE
    WHEN is_global THEN 0
    ELSE 1
END))
);


ALTER TABLE public.user_permission OWNER TO wrestling;

--
-- Name: user_permission_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.user_permission_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_permission_id_seq OWNER TO wrestling;

--
-- Name: user_permission_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.user_permission_id_seq OWNED BY public.user_permission.id;


--
-- Name: weight_class; Type: TABLE; Schema: public; Owner: wrestling
--

CREATE TABLE public.weight_class (
    id integer NOT NULL,
    suffix character varying(255),
    weight smallint NOT NULL,
    style public.wrestling_style DEFAULT 'free'::public.wrestling_style NOT NULL,
    unit public.weight_unit
);


ALTER TABLE public.weight_class OWNER TO wrestling;

--
-- Name: weight_class_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.weight_class_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.weight_class_id_seq OWNER TO wrestling;

--
-- Name: weight_class_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.weight_class_id_seq OWNED BY public.weight_class.id;


--
-- Name: wrestling_event_id_seq; Type: SEQUENCE; Schema: public; Owner: wrestling
--

CREATE SEQUENCE public.wrestling_event_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.wrestling_event_id_seq OWNER TO wrestling;

--
-- Name: wrestling_event_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: wrestling
--

ALTER SEQUENCE public.wrestling_event_id_seq OWNED BY public.wrestling_event.id;


--
-- Name: age_category id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.age_category ALTER COLUMN id SET DEFAULT nextval('public.age_category_id_seq'::regclass);


--
-- Name: athlete_bout_state id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.athlete_bout_state ALTER COLUMN id SET DEFAULT nextval('public.participant_state_id_seq'::regclass);


--
-- Name: bout id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout ALTER COLUMN id SET DEFAULT nextval('public.bout_id_seq'::regclass);


--
-- Name: bout_action id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_action ALTER COLUMN id SET DEFAULT nextval('public.bout_action_id_seq'::regclass);


--
-- Name: bout_config id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_config ALTER COLUMN id SET DEFAULT nextval('public.bout_config_id_seq'::regclass);


--
-- Name: bout_result_rule id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_result_rule ALTER COLUMN id SET DEFAULT nextval('public.bout_result_rule_id_seq'::regclass);


--
-- Name: club id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.club ALTER COLUMN id SET DEFAULT nextval('public.club_id_seq'::regclass);


--
-- Name: competition id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition ALTER COLUMN id SET DEFAULT nextval('public.competition_id_seq'::regclass);


--
-- Name: competition_age_category id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_age_category ALTER COLUMN id SET DEFAULT nextval('public.competition_age_category_id_seq'::regclass);


--
-- Name: competition_bout id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_bout ALTER COLUMN id SET DEFAULT nextval('public.competition_bout_id_seq'::regclass);


--
-- Name: competition_lineup id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup ALTER COLUMN id SET DEFAULT nextval('public.competition_lineup_id_seq'::regclass);


--
-- Name: competition_lineup_membership id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup_membership ALTER COLUMN id SET DEFAULT nextval('public.competition_lineup_membership_id_seq'::regclass);


--
-- Name: competition_participation id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_participation ALTER COLUMN id SET DEFAULT nextval('public.competition_participation_id_seq'::regclass);


--
-- Name: competition_person id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_person ALTER COLUMN id SET DEFAULT nextval('public.event_person_id_seq'::regclass);


--
-- Name: competition_system_affiliation id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_system_affiliation ALTER COLUMN id SET DEFAULT nextval('public.competition_system_affiliation_id_seq'::regclass);


--
-- Name: competition_system_phase id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_system_phase ALTER COLUMN id SET DEFAULT nextval('public.competition_system_phase_id_seq'::regclass);


--
-- Name: competition_weight_category id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_weight_category ALTER COLUMN id SET DEFAULT nextval('public.competition_weight_category_id_seq'::regclass);


--
-- Name: division id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division ALTER COLUMN id SET DEFAULT nextval('public.division_id_seq'::regclass);


--
-- Name: division_weight_class id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division_weight_class ALTER COLUMN id SET DEFAULT nextval('public.division_weight_class_id_seq'::regclass);


--
-- Name: league id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league ALTER COLUMN id SET DEFAULT nextval('public.league_id_seq'::regclass);


--
-- Name: league_team_participation id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_team_participation ALTER COLUMN id SET DEFAULT nextval('public.league_team_participation_id_seq'::regclass);


--
-- Name: league_weight_class id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_weight_class ALTER COLUMN id SET DEFAULT nextval('public.league_weight_class_id_seq'::regclass);


--
-- Name: membership id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.membership ALTER COLUMN id SET DEFAULT nextval('public.membership_id_seq'::regclass);


--
-- Name: organization id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.organization ALTER COLUMN id SET DEFAULT nextval('public.organization_id_seq'::regclass);


--
-- Name: person id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.person ALTER COLUMN id SET DEFAULT nextval('public.person_id_seq'::regclass);


--
-- Name: secured_user id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.secured_user ALTER COLUMN id SET DEFAULT nextval('public.user_id_seq'::regclass);


--
-- Name: team id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team ALTER COLUMN id SET DEFAULT nextval('public.team_id_seq'::regclass);


--
-- Name: team_club_affiliation id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_club_affiliation ALTER COLUMN id SET DEFAULT nextval('public.team_club_affiliation_id_seq'::regclass);


--
-- Name: team_lineup id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup ALTER COLUMN id SET DEFAULT nextval('public.lineup_id_seq'::regclass);


--
-- Name: team_lineup_membership id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_membership ALTER COLUMN id SET DEFAULT nextval('public.team_lineup_membership_id_seq'::regclass);


--
-- Name: team_lineup_participation id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_participation ALTER COLUMN id SET DEFAULT nextval('public.participation_id_seq'::regclass);


--
-- Name: team_match id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match ALTER COLUMN id SET DEFAULT nextval('public.team_match_id_seq'::regclass);


--
-- Name: team_match_bout id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_bout ALTER COLUMN id SET DEFAULT nextval('public.team_match_bout_id_seq'::regclass);


--
-- Name: team_match_person id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_person ALTER COLUMN id SET DEFAULT nextval('public.team_match_person_id_seq'::regclass);


--
-- Name: user_permission id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission ALTER COLUMN id SET DEFAULT nextval('public.user_permission_id_seq'::regclass);


--
-- Name: weight_class id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.weight_class ALTER COLUMN id SET DEFAULT nextval('public.weight_class_id_seq'::regclass);


--
-- Name: wrestling_event id; Type: DEFAULT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.wrestling_event ALTER COLUMN id SET DEFAULT nextval('public.wrestling_event_id_seq'::regclass);


--
-- Data for Name: age_category; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.age_category (id, org_sync_id, organization_id, name, min_age, max_age) FROM stdin;
1	\N	1	A-Juniors (U17)	15	17
2	\N	1	B-Juniors (U14)	13	14
3	\N	1	C-Juniors (U12)	11	12
4	\N	1	D-Juniors (U10)	9	10
5	\N	1	E-Juniors (U8)	6	8
\.


--
-- Data for Name: api_metadata; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.api_metadata (entity_id, entity_type, last_import) FROM stdin;
\.


--
-- Data for Name: athlete_bout_state; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.athlete_bout_state (id, classification_points, membership_id, activity_time_millis, injury_time_millis, is_injury_time_running, bleeding_injury_time_millis, is_bleeding_injury_time_running) FROM stdin;
26	\N	9	\N	\N	f	\N	f
31	\N	21	\N	\N	f	\N	f
32	\N	13	\N	\N	f	\N	f
33	\N	4	\N	\N	f	\N	f
34	\N	8	\N	\N	f	\N	f
35	\N	1	\N	\N	f	\N	f
36	\N	10	\N	\N	f	\N	f
40	\N	19	\N	\N	f	\N	f
41	\N	12	\N	\N	f	\N	f
44	\N	2	\N	\N	f	\N	f
45	\N	15	\N	\N	f	\N	f
46	\N	22	\N	\N	f	\N	f
47	\N	5	\N	\N	f	\N	f
50	\N	20	\N	\N	f	\N	f
51	\N	9	\N	\N	f	\N	f
52	\N	1	\N	\N	f	\N	f
53	\N	13	\N	\N	f	\N	f
56	\N	4	\N	\N	f	\N	f
57	\N	8	\N	\N	f	\N	f
62	\N	18	\N	\N	f	\N	f
65	\N	19	\N	\N	f	\N	f
66	\N	12	\N	\N	f	\N	f
69	\N	2	\N	\N	f	\N	f
70	\N	7	\N	\N	f	\N	f
73	\N	3	\N	\N	f	\N	f
74	\N	5	\N	\N	f	\N	f
75	\N	17	\N	\N	f	\N	f
76	\N	9	\N	\N	f	\N	f
\.


--
-- Data for Name: bout; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.bout (id, red_id, blue_id, winner_role, bout_result, duration_millis, org_sync_id, organization_id, comment, is_running) FROM stdin;
28	33	34	\N	\N	0	\N	\N	\N	f
29	35	36	\N	\N	0	\N	\N	\N	f
32	40	41	\N	\N	0	\N	\N	\N	f
34	44	45	\N	\N	0	\N	\N	\N	f
35	46	47	\N	\N	0	\N	\N	\N	f
37	50	51	\N	\N	0	\N	\N	\N	f
38	52	53	\N	\N	0	\N	\N	\N	f
40	56	57	\N	\N	0	\N	\N	\N	f
45	65	66	\N	\N	0	\N	\N	\N	f
47	69	70	\N	\N	0	\N	\N	\N	f
49	73	74	\N	\N	0	\N	\N	\N	f
50	75	76	\N	\N	0	\N	\N	\N	f
27	31	32	\N	\N	0	\N	\N	\N	f
43	62	\N	\N	\N	0	\N	\N	Test Bout Comment	f
\.


--
-- Data for Name: bout_action; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.bout_action (id, duration_millis, point_count, action_type, bout_role, bout_id) FROM stdin;
\.


--
-- Data for Name: bout_config; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.bout_config (id, period_duration_secs, break_duration_secs, activity_duration_secs, injury_duration_secs, period_count, bleeding_injury_duration_secs) FROM stdin;
1	180	30	30	30	2	\N
\.


--
-- Data for Name: bout_result_rule; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.bout_result_rule (id, bout_config_id, bout_result, winner_technical_points, loser_technical_points, technical_points_difference, winner_classification_points, loser_classification_points, style) FROM stdin;
1	1	vfa	\N	\N	\N	4	0	\N
2	1	vin	\N	\N	\N	4	0	\N
3	1	vca	\N	\N	\N	4	0	\N
4	1	vsu	\N	\N	15	4	0	\N
5	1	vpo	\N	\N	8	3	0	\N
6	1	vpo	\N	\N	3	2	0	\N
8	1	vfo	\N	\N	\N	4	0	\N
9	1	dsq	\N	\N	\N	4	0	\N
10	1	bothDsq	\N	\N	\N	0	0	\N
11	1	bothVfo	\N	\N	\N	0	0	\N
12	1	bothVin	\N	\N	\N	0	0	\N
7	1	vpo	1	\N	0	1	0	\N
13	1	vfw	\N	\N	\N	4	0	\N
14	1	bothVfw	\N	\N	\N	0	0	\N
\.


--
-- Data for Name: club; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.club (id, no, name, organization_id, org_sync_id, image_uri) FROM stdin;
2	12345	Springfield Wrestlers	1	\N	\N
1	05432	Quahog Hunters	1	\N	\N
\.


--
-- Data for Name: competition; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition (id, date, location, visitors_count, comment, no, organization_id, org_sync_id, end_date, name, bout_config_id, mat_count, max_ranking) FROM stdin;
1	2021-07-17 00:00:00+00	Quahog	15	\N	\N	1	\N	\N	The Griffin-Simpson Competition	1	0	10
\.


--
-- Data for Name: competition_age_category; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_age_category (id, age_category_id, competition_id, pos, skipped_cycles) FROM stdin;
3	3	1	1	{}
1	1	1	3	{}
2	2	1	2	{}
\.


--
-- Data for Name: competition_bout; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_bout (id, competition_id, bout_id, pos, mat, round, weight_category_id, round_type, rank, phase_pos) FROM stdin;
\.


--
-- Data for Name: competition_lineup; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_lineup (id, competition_id, club_id) FROM stdin;
1	1	2
2	1	1
\.


--
-- Data for Name: competition_lineup_membership; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_lineup_membership (id, competition_lineup_id, membership_id, lineup_role) FROM stdin;
1	1	16	leader
2	2	14	leader
3	1	17	coach
4	2	11	coach
\.


--
-- Data for Name: competition_participation; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_participation (id, competition_lineup_id, membership_id, weight_category_id, weight, contestant_status, pool_groups, pool_draw_numbers, eligibility_status_text) FROM stdin;
\.


--
-- Data for Name: competition_person; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_person (id, competition_id, person_id, person_role) FROM stdin;
1	1	12	steward
2	1	9	referee
3	1	18	transcriptWriter
\.


--
-- Data for Name: competition_system_affiliation; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_system_affiliation (id, competition_id, max_contestants) FROM stdin;
1	1	6
2	1	\N
\.


--
-- Data for Name: competition_system_phase; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_system_phase (id, competition_system_affiliation_id, competition_system, pool_group_count, cross_over, max_rank, pos) FROM stdin;
\.


--
-- Data for Name: competition_weight_category; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.competition_weight_category (id, org_sync_id, organization_id, weight_class_id, competition_id, pos, skipped_cycles, competition_age_category_id, competition_system_affiliation_id, paired_round_by_phase) FROM stdin;
3	\N	\N	35	1	0	{}	3	\N	{}
1	\N	\N	33	1	1	{}	2	\N	{}
2	\N	\N	34	1	2	{}	2	\N	{}
\.


--
-- Data for Name: division; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.division (id, name, start_date, end_date, bout_config_id, season_partitions, parent_id, organization_id, org_sync_id) FROM stdin;
1	National League	2024-01-01	2025-01-01	1	2	\N	1	\N
2	National League Junior	2024-01-01	2025-01-01	1	2	\N	1	\N
\.


--
-- Data for Name: division_weight_class; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.division_weight_class (id, division_id, weight_class_id, pos, season_partition, org_sync_id, organization_id) FROM stdin;
7	2	1	5	\N	\N	\N
1	1	1	1	0	\N	\N
6	1	10	2	0	\N	\N
5	1	2	3	0	\N	\N
2	1	3	5	0	\N	\N
4	1	7	6	0	\N	\N
3	1	4	7	0	\N	\N
9	1	12	8	0	\N	\N
10	1	13	9	0	\N	\N
11	1	14	10	0	\N	\N
13	1	16	12	0	\N	\N
14	1	17	13	0	\N	\N
15	1	18	14	0	\N	\N
16	1	19	1	1	\N	\N
17	1	20	2	1	\N	\N
18	1	21	3	1	\N	\N
19	1	22	4	1	\N	\N
8	1	11	4	0	\N	\N
12	1	15	11	0	\N	\N
20	1	23	5	1	\N	\N
21	1	24	6	1	\N	\N
22	1	25	7	1	\N	\N
23	1	26	8	1	\N	\N
24	1	27	9	1	\N	\N
25	1	28	10	1	\N	\N
26	1	29	11	1	\N	\N
27	1	30	12	1	\N	\N
29	1	32	14	1	\N	\N
28	1	31	13	1	\N	\N
\.


--
-- Data for Name: image; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.image (hash, mime_type, data, file_name, created_by, created_at) FROM stdin;
\.


--
-- Data for Name: league; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.league (id, name, start_date, end_date, division_id, org_sync_id, organization_id, bout_days) FROM stdin;
2	North Jn	2021-10-01	2022-10-01	2	\N	1	14
1	South	2021-10-01	2022-10-01	1	\N	1	14
3	North	2021-10-01	2022-10-01	1	\N	1	14
\.


--
-- Data for Name: league_team_participation; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.league_team_participation (id, league_id, team_id) FROM stdin;
1	1	1
2	2	2
3	3	3
4	3	1
5	1	3
\.


--
-- Data for Name: league_weight_class; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.league_weight_class (id, league_id, weight_class_id, pos, season_partition, org_sync_id, organization_id) FROM stdin;
\.


--
-- Data for Name: membership; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.membership (id, person_id, club_id, no, org_sync_id, organization_id) FROM stdin;
22	23	2	\N	\N	1
20	21	2	\N	\N	1
18	19	2	\N	\N	1
17	18	2	\N	\N	1
11	12	1	\N	\N	1
13	14	1	\N	\N	1
9	10	1	\N	\N	1
3	3	2	\N	\N	1
2	2	2	\N	\N	1
4	4	2	\N	\N	1
7	7	1	\N	\N	1
5	5	1	1234	\N	1
16	17	2	\N	\N	1
8	8	1	\N	\N	1
21	22	2	\N	\N	1
1	1	2	\N	\N	1
10	11	1	\N	\N	1
12	13	1	\N	\N	1
19	20	2	\N	\N	1
6	6	1	\N	\N	1
15	16	1	\N	\N	1
14	15	1	\N	\N	1
\.


--
-- Data for Name: migration; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.migration (semver, min_client_version) FROM stdin;
0.3.17-pre.6	0.3.15
\.


--
-- Data for Name: organization; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.organization (id, name, abbreviation, parent_id, api_provider, report_provider, image_uri) FROM stdin;
1	United World Wrestling	UWW	\N	\N	\N	\N
\.


--
-- Data for Name: person; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.person (id, prename, surname, birth_date, gender, nationality, org_sync_id, organization_id, image_uri) FROM stdin;
18	Ned	Flanders	1964-03-08	male	\N	\N	1	\N
22	Maggie	Simpson	2020-03-07	female	\N	\N	1	\N
15	Adam	West	1967-03-08	male	\N	\N	1	\N
13	Cleveland	Brown	1985-03-08	male	\N	\N	1	\N
23	Nelson	Muntz	\N	male	\N	\N	1	\N
20	Krusty	Clown	1983-03-08	male	\N	\N	1	\N
9	Mr	Referee	\N	other	\N	\N	1	\N
10	Glenn	Quagmire	1982-03-08	male	\N	\N	1	\N
12	Joe	Swanson	1976-03-08	male	\N	\N	1	\N
11	Brian	Griffin	2000-03-07	male	\N	\N	1	\N
21	Moe	Szyslak	1981-03-08	male	\N	\N	1	\N
19	Milhouse	Van Houten	2004-03-07	male	\N	\N	1	\N
17	Mr.	Burns	1925-03-08	male	\N	\N	1	\N
16	Bonnie	Swanson	1991-03-08	female	\N	\N	1	\N
14	Stewie	Griffin	2021-03-07	male	\N	\N	1	\N
5	Chris	Griffin	2005-03-08	male	\N	\N	1	\N
8	Peter	Griffin	1975-03-08	male	\N	\N	1	\N
7	Lois	Griffin	1979-03-08	female	\N	\N	1	\N
4	Homer	Simpson	1975-07-08	male	\N	\N	1	\N
2	Bart	Simpson	2007-07-08	male	\N	\N	1	\N
3	March	Simpson	1980-07-08	female	\N	\N	1	\N
6	Meg	Griffin	2007-03-08	female	\N	\N	1	\N
1	Lisa	Simpson	2010-07-08	female	USA	\N	1	\N
\.


--
-- Data for Name: secured_user; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.secured_user (id, username, password_hash, email, person_id, salt, created_at, is_email_verified, email_verification_code, email_verification_code_expiration_date) FROM stdin;
1	admin	\\xb2950268d52c1d17f1b35edd35c071be3d320b488c81425c6b144340963e524a		\N	924VOg==	2024-08-25	f	\N	\N
\.


--
-- Data for Name: team; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team (id, name, description, org_sync_id, organization_id) FROM stdin;
3	Quahog Hunters II	2. Team Men	\N	1
2	Springfield Wrestlers Jn	Juniors	\N	1
1	Springfield Wrestlers	1. Team Men	\N	1
\.


--
-- Data for Name: team_club_affiliation; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team_club_affiliation (id, team_id, club_id) FROM stdin;
1	3	1
2	2	2
3	1	2
\.


--
-- Data for Name: team_lineup; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team_lineup (id, team_id, classification_points) FROM stdin;
3	2	\N
4	3	\N
2	3	\N
1	1	\N
\.


--
-- Data for Name: team_lineup_membership; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team_lineup_membership (id, lineup_id, membership_id, lineup_role) FROM stdin;
1	1	16	leader
2	2	14	leader
3	1	4	coach
4	2	8	coach
\.


--
-- Data for Name: team_lineup_participation; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team_lineup_participation (id, membership_id, lineup_id, weight_class_id, weight, is_substitute, eligibility_status_text) FROM stdin;
4	4	1	10	110.00	f	\N
8	8	2	10	129.80	f	\N
13	21	1	19	40.00	f	\N
14	4	1	20	110.00	f	\N
9	2	1	23	66.00	f	\N
10	19	1	22	98.00	f	\N
11	20	1	25	75.00	f	\N
15	1	1	21	61.00	f	\N
12	22	1	24	86.00	f	\N
1	1	1	1	50.12	f	\N
16	18	1	28	61.00	f	\N
20	19	1	29	97.00	f	\N
21	17	1	32	75.00	f	\N
22	2	1	30	66.00	f	\N
3	3	1	31	77.12	f	\N
23	8	2	20	130.00	f	\N
24	13	2	19	56.00	f	\N
25	15	2	23	66.00	f	\N
26	10	2	21	61.00	f	\N
7	5	2	31	80.20	f	\N
27	12	2	29	98.00	f	\N
28	12	2	22	98.00	f	\N
29	7	2	30	66.00	f	\N
5	13	2	26	55.30	f	\N
30	5	2	24	86.00	f	\N
6	9	2	32	70.95	f	\N
31	9	2	25	75.00	f	\N
\.


--
-- Data for Name: team_match; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team_match (id, date, location, visitors_count, comment, no, organization_id, org_sync_id, end_date, home_id, guest_id, league_id, season_partition) FROM stdin;
1	2021-07-10 00:00:00+00	Springfield	\N	\N		1	\N	\N	1	2	1	1
\.


--
-- Data for Name: team_match_bout; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team_match_bout (id, team_match_id, bout_id, pos, org_sync_id, organization_id, weight_class_id) FROM stdin;
25	1	27	0	\N	\N	19
26	1	28	1	\N	\N	20
27	1	29	2	\N	\N	21
30	1	32	3	\N	\N	22
32	1	34	4	\N	\N	23
33	1	35	5	\N	\N	24
35	1	37	6	\N	\N	25
36	1	38	7	\N	\N	26
38	1	40	8	\N	\N	27
41	1	43	9	\N	\N	28
43	1	45	10	\N	\N	29
45	1	47	11	\N	\N	30
47	1	49	12	\N	\N	31
48	1	50	13	\N	\N	32
\.


--
-- Data for Name: team_match_person; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.team_match_person (id, team_match_id, person_id, person_role) FROM stdin;
\.


--
-- Data for Name: user_permission; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.user_permission (id, user_id, privilege, is_global, organization_id, club_id, competition_id, team_match_id) FROM stdin;
1	1	admin	t	\N	\N	\N	\N
\.


--
-- Data for Name: weight_class; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.weight_class (id, suffix, weight, style, unit) FROM stdin;
6	B	75	greco	kilogram
8	\N	86	greco	kilogram
9	\N	98	free	kilogram
5	A	75	free	kilogram
1		57	free	kilogram
10		130	free	kilogram
2		61	greco	kilogram
3		66	free	kilogram
7		86	free	kilogram
4		75	greco	kilogram
12		57	greco	kilogram
13		130	greco	kilogram
14		61	free	kilogram
16		66	greco	kilogram
17		86	greco	kilogram
18		75	free	kilogram
19		57	greco	kilogram
20		130	greco	kilogram
21		61	free	kilogram
22		98	free	kilogram
11		98	greco	kilogram
15		98	free	kilogram
23		66	greco	kilogram
24		86	greco	kilogram
25		75	free	kilogram
26		57	free	kilogram
27		130	free	kilogram
28		61	greco	kilogram
29		98	greco	kilogram
30		66	free	kilogram
32		75	greco	kilogram
31		86	free	kilogram
35	\N	42	free	kilogram
33	\N	68	free	kilogram
34	\N	75	free	kilogram
\.


--
-- Data for Name: wrestling_event; Type: TABLE DATA; Schema: public; Owner: wrestling
--

COPY public.wrestling_event (id, date, location, visitors_count, comment, no, organization_id, org_sync_id, end_date) FROM stdin;
\.


--
-- Name: age_category_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.age_category_id_seq', 5, true);


--
-- Name: bout_action_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.bout_action_id_seq', 4, true);


--
-- Name: bout_config_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.bout_config_id_seq', 1, true);


--
-- Name: bout_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.bout_id_seq', 51, true);


--
-- Name: bout_result_rule_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.bout_result_rule_id_seq', 14, true);


--
-- Name: club_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.club_id_seq', 2, true);


--
-- Name: competition_age_category_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_age_category_id_seq', 3, true);


--
-- Name: competition_bout_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_bout_id_seq', 1, false);


--
-- Name: competition_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_id_seq', 1, true);


--
-- Name: competition_lineup_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_lineup_id_seq', 2, true);


--
-- Name: competition_lineup_membership_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_lineup_membership_id_seq', 4, true);


--
-- Name: competition_participation_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_participation_id_seq', 1, false);


--
-- Name: competition_system_affiliation_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_system_affiliation_id_seq', 2, true);


--
-- Name: competition_system_phase_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_system_phase_id_seq', 1, false);


--
-- Name: competition_weight_category_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.competition_weight_category_id_seq', 3, true);


--
-- Name: division_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.division_id_seq', 2, true);


--
-- Name: division_weight_class_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.division_weight_class_id_seq', 29, true);


--
-- Name: event_person_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.event_person_id_seq', 3, true);


--
-- Name: league_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.league_id_seq', 3, true);


--
-- Name: league_team_participation_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.league_team_participation_id_seq', 5, true);


--
-- Name: league_weight_class_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.league_weight_class_id_seq', 1, false);


--
-- Name: lineup_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.lineup_id_seq', 4, true);


--
-- Name: membership_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.membership_id_seq', 22, true);


--
-- Name: organization_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.organization_id_seq', 1, true);


--
-- Name: participant_state_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.participant_state_id_seq', 78, true);


--
-- Name: participation_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.participation_id_seq', 31, true);


--
-- Name: person_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.person_id_seq', 23, true);


--
-- Name: team_club_affiliation_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.team_club_affiliation_id_seq', 3, true);


--
-- Name: team_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.team_id_seq', 3, true);


--
-- Name: team_lineup_membership_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.team_lineup_membership_id_seq', 4, true);


--
-- Name: team_match_bout_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.team_match_bout_id_seq', 49, true);


--
-- Name: team_match_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.team_match_id_seq', 1, true);


--
-- Name: team_match_person_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.team_match_person_id_seq', 1, false);


--
-- Name: user_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.user_id_seq', 1, true);


--
-- Name: user_permission_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.user_permission_id_seq', 1, true);


--
-- Name: weight_class_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.weight_class_id_seq', 35, true);


--
-- Name: wrestling_event_id_seq; Type: SEQUENCE SET; Schema: public; Owner: wrestling
--

SELECT pg_catalog.setval('public.wrestling_event_id_seq', 1, true);


--
-- Name: age_category age_category_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.age_category
    ADD CONSTRAINT age_category_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: age_category age_category_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.age_category
    ADD CONSTRAINT age_category_pk PRIMARY KEY (id);


--
-- Name: api_metadata api_metadata_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.api_metadata
    ADD CONSTRAINT api_metadata_pk PRIMARY KEY (entity_id, entity_type);


--
-- Name: athlete_bout_state athlete_bout_state_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.athlete_bout_state
    ADD CONSTRAINT athlete_bout_state_pk PRIMARY KEY (id);


--
-- Name: bout_action bout_action_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_action
    ADD CONSTRAINT bout_action_pk PRIMARY KEY (id);


--
-- Name: bout_config bout_config_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_config
    ADD CONSTRAINT bout_config_pk PRIMARY KEY (id);


--
-- Name: bout bout_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout
    ADD CONSTRAINT bout_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: bout bout_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout
    ADD CONSTRAINT bout_pk PRIMARY KEY (id);


--
-- Name: bout_result_rule bout_result_rule_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_result_rule
    ADD CONSTRAINT bout_result_rule_pk PRIMARY KEY (id);


--
-- Name: club club_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.club
    ADD CONSTRAINT club_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: club club_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.club
    ADD CONSTRAINT club_pk PRIMARY KEY (id);


--
-- Name: competition_age_category competition_age_category_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_age_category
    ADD CONSTRAINT competition_age_category_pk PRIMARY KEY (id);


--
-- Name: competition_bout competition_bout_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_bout
    ADD CONSTRAINT competition_bout_pk PRIMARY KEY (id);


--
-- Name: competition_lineup_membership competition_lineup_membership_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup_membership
    ADD CONSTRAINT competition_lineup_membership_pk PRIMARY KEY (id);


--
-- Name: competition_lineup_membership competition_lineup_membership_uk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup_membership
    ADD CONSTRAINT competition_lineup_membership_uk UNIQUE (competition_lineup_id, membership_id, lineup_role);


--
-- Name: competition_lineup competition_lineup_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup
    ADD CONSTRAINT competition_lineup_pk PRIMARY KEY (id);


--
-- Name: competition_participation competition_participation_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_participation
    ADD CONSTRAINT competition_participation_pk PRIMARY KEY (id);


--
-- Name: competition competition_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition
    ADD CONSTRAINT competition_pk PRIMARY KEY (id);


--
-- Name: competition_system_affiliation competition_system_affiliation_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_system_affiliation
    ADD CONSTRAINT competition_system_affiliation_pk PRIMARY KEY (id);


--
-- Name: competition_system_phase competition_system_phase_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_system_phase
    ADD CONSTRAINT competition_system_phase_pk PRIMARY KEY (id);


--
-- Name: competition_weight_category competition_weight_category_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_weight_category
    ADD CONSTRAINT competition_weight_category_pk PRIMARY KEY (id);


--
-- Name: division division_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division
    ADD CONSTRAINT division_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: division division_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division
    ADD CONSTRAINT division_pk PRIMARY KEY (id);


--
-- Name: division_weight_class division_weight_class_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division_weight_class
    ADD CONSTRAINT division_weight_class_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: division_weight_class division_weight_class_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division_weight_class
    ADD CONSTRAINT division_weight_class_pk PRIMARY KEY (id);


--
-- Name: competition_person event_person_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_person
    ADD CONSTRAINT event_person_pk PRIMARY KEY (id);


--
-- Name: image image_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.image
    ADD CONSTRAINT image_pk PRIMARY KEY (hash);


--
-- Name: league league_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league
    ADD CONSTRAINT league_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: league league_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league
    ADD CONSTRAINT league_pk PRIMARY KEY (id);


--
-- Name: league_team_participation league_team_participation_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_team_participation
    ADD CONSTRAINT league_team_participation_pk PRIMARY KEY (id);


--
-- Name: league_team_participation league_team_participation_pk2; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_team_participation
    ADD CONSTRAINT league_team_participation_pk2 UNIQUE (league_id, team_id);


--
-- Name: league_weight_class league_weight_class_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_weight_class
    ADD CONSTRAINT league_weight_class_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: league_weight_class league_weight_class_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_weight_class
    ADD CONSTRAINT league_weight_class_pk PRIMARY KEY (id);


--
-- Name: membership membership_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: membership membership_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_pk PRIMARY KEY (id);


--
-- Name: membership membership_pkey; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_pkey UNIQUE (person_id, club_id);


--
-- Name: organization organization_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.organization
    ADD CONSTRAINT organization_pk PRIMARY KEY (id);


--
-- Name: person person_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.person
    ADD CONSTRAINT person_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: person person_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.person
    ADD CONSTRAINT person_pk PRIMARY KEY (id);


--
-- Name: secured_user secured_user_email_unique; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.secured_user
    ADD CONSTRAINT secured_user_email_unique UNIQUE (email);


--
-- Name: team_club_affiliation team_club_affiliation_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_club_affiliation
    ADD CONSTRAINT team_club_affiliation_pk PRIMARY KEY (id);


--
-- Name: team_club_affiliation team_club_affiliation_pk_2; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_club_affiliation
    ADD CONSTRAINT team_club_affiliation_pk_2 UNIQUE (team_id, club_id);


--
-- Name: team_lineup_membership team_lineup_membership_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_membership
    ADD CONSTRAINT team_lineup_membership_pk PRIMARY KEY (id);


--
-- Name: team_lineup_membership team_lineup_membership_uk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_membership
    ADD CONSTRAINT team_lineup_membership_uk UNIQUE (lineup_id, membership_id, lineup_role);


--
-- Name: team_lineup_participation team_lineup_participation_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_participation
    ADD CONSTRAINT team_lineup_participation_pk PRIMARY KEY (id);


--
-- Name: team_lineup_participation team_lineup_participation_weight_class_uk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_participation
    ADD CONSTRAINT team_lineup_participation_weight_class_uk UNIQUE (lineup_id, weight_class_id, is_substitute);


--
-- Name: team_lineup team_lineup_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup
    ADD CONSTRAINT team_lineup_pk PRIMARY KEY (id);


--
-- Name: team_match_bout team_match_bout_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_bout
    ADD CONSTRAINT team_match_bout_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: team_match_bout team_match_bout_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_bout
    ADD CONSTRAINT team_match_bout_pk PRIMARY KEY (id);


--
-- Name: team_match_person team_match_person_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_person
    ADD CONSTRAINT team_match_person_pk PRIMARY KEY (id);


--
-- Name: team_match team_match_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match
    ADD CONSTRAINT team_match_pk PRIMARY KEY (id);


--
-- Name: team team_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team
    ADD CONSTRAINT team_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: team team_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team
    ADD CONSTRAINT team_pk PRIMARY KEY (id);


--
-- Name: user_permission user_permission_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission
    ADD CONSTRAINT user_permission_pk PRIMARY KEY (id);


--
-- Name: user_permission user_permission_scope_unique; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission
    ADD CONSTRAINT user_permission_scope_unique UNIQUE NULLS NOT DISTINCT (user_id, organization_id, club_id, competition_id, team_match_id);


--
-- Name: secured_user user_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.secured_user
    ADD CONSTRAINT user_pk PRIMARY KEY (id);


--
-- Name: secured_user user_pk_2; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.secured_user
    ADD CONSTRAINT user_pk_2 UNIQUE (username);


--
-- Name: weight_class weight_class_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.weight_class
    ADD CONSTRAINT weight_class_pk PRIMARY KEY (id);


--
-- Name: wrestling_event wrestling_event_org_sync_id_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.wrestling_event
    ADD CONSTRAINT wrestling_event_org_sync_id_pk UNIQUE (org_sync_id, organization_id);


--
-- Name: wrestling_event wrestling_event_pk; Type: CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.wrestling_event
    ADD CONSTRAINT wrestling_event_pk PRIMARY KEY (id);


--
-- Name: age_category_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX age_category_organization_id_index ON public.age_category USING btree (organization_id);


--
-- Name: athlete_bout_state_membership_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX athlete_bout_state_membership_id_index ON public.athlete_bout_state USING btree (membership_id);


--
-- Name: bout_action_bout_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX bout_action_bout_id_index ON public.bout_action USING btree (bout_id);


--
-- Name: bout_blue_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX bout_blue_id_index ON public.bout USING btree (blue_id);


--
-- Name: bout_config_id_uindex; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE UNIQUE INDEX bout_config_id_uindex ON public.bout_config USING btree (id);


--
-- Name: bout_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX bout_organization_id_index ON public.bout USING btree (organization_id);


--
-- Name: bout_red_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX bout_red_id_index ON public.bout USING btree (red_id);


--
-- Name: bout_result_rule_bout_config_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX bout_result_rule_bout_config_id_index ON public.bout_result_rule USING btree (bout_config_id);


--
-- Name: club_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX club_organization_id_index ON public.club USING btree (organization_id);


--
-- Name: competition_age_category_age_category_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_age_category_age_category_id_index ON public.competition_age_category USING btree (age_category_id);


--
-- Name: competition_age_category_competition_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_age_category_competition_id_index ON public.competition_age_category USING btree (competition_id);


--
-- Name: competition_bout_bout_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_bout_bout_id_index ON public.competition_bout USING btree (bout_id);


--
-- Name: competition_bout_competition_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_bout_competition_id_index ON public.competition_bout USING btree (competition_id);


--
-- Name: competition_bout_config_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_bout_config_id_index ON public.competition USING btree (bout_config_id);


--
-- Name: competition_bout_weight_category_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_bout_weight_category_id_index ON public.competition_bout USING btree (weight_category_id);


--
-- Name: competition_lineup_club_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_lineup_club_id_index ON public.competition_lineup USING btree (club_id);


--
-- Name: competition_lineup_competition_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_lineup_competition_id_index ON public.competition_lineup USING btree (competition_id);


--
-- Name: competition_lineup_membership_membership_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_lineup_membership_membership_id_index ON public.competition_lineup_membership USING btree (membership_id);


--
-- Name: competition_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_organization_id_index ON public.competition USING btree (organization_id);


--
-- Name: competition_participation_competition_lineup_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_participation_competition_lineup_id_index ON public.competition_participation USING btree (competition_lineup_id);


--
-- Name: competition_participation_membership_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_participation_membership_id_index ON public.competition_participation USING btree (membership_id);


--
-- Name: competition_participation_weight_category_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_participation_weight_category_id_index ON public.competition_participation USING btree (weight_category_id);


--
-- Name: competition_person_competition_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_person_competition_id_index ON public.competition_person USING btree (competition_id);


--
-- Name: competition_person_person_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_person_person_id_index ON public.competition_person USING btree (person_id);


--
-- Name: competition_system_affiliation_competition_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_system_affiliation_competition_id_index ON public.competition_system_affiliation USING btree (competition_id);


--
-- Name: competition_system_phase_system_affiliation_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_system_phase_system_affiliation_id_index ON public.competition_system_phase USING btree (competition_system_affiliation_id);


--
-- Name: competition_weight_category_competition_age_category_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_weight_category_competition_age_category_id_index ON public.competition_weight_category USING btree (competition_age_category_id);


--
-- Name: competition_weight_category_competition_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_weight_category_competition_id_index ON public.competition_weight_category USING btree (competition_id);


--
-- Name: competition_weight_category_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_weight_category_organization_id_index ON public.competition_weight_category USING btree (organization_id);


--
-- Name: competition_weight_category_system_affiliation_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_weight_category_system_affiliation_id_index ON public.competition_weight_category USING btree (competition_system_affiliation_id);


--
-- Name: competition_weight_category_weight_class_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX competition_weight_category_weight_class_id_index ON public.competition_weight_category USING btree (weight_class_id);


--
-- Name: division_bout_config_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX division_bout_config_id_index ON public.division USING btree (bout_config_id);


--
-- Name: division_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX division_organization_id_index ON public.division USING btree (organization_id);


--
-- Name: division_parent_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX division_parent_id_index ON public.division USING btree (parent_id);


--
-- Name: division_weight_class_division_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX division_weight_class_division_id_index ON public.division_weight_class USING btree (division_id);


--
-- Name: division_weight_class_id_uindex; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE UNIQUE INDEX division_weight_class_id_uindex ON public.division_weight_class USING btree (id);


--
-- Name: division_weight_class_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX division_weight_class_organization_id_index ON public.division_weight_class USING btree (organization_id);


--
-- Name: division_weight_class_weight_class_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX division_weight_class_weight_class_id_index ON public.division_weight_class USING btree (weight_class_id);


--
-- Name: event_person_id_uindex; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE UNIQUE INDEX event_person_id_uindex ON public.competition_person USING btree (id);


--
-- Name: image_created_by_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX image_created_by_index ON public.image USING btree (created_by);


--
-- Name: league_division_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX league_division_id_index ON public.league USING btree (division_id);


--
-- Name: league_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX league_organization_id_index ON public.league USING btree (organization_id);


--
-- Name: league_team_participation_id_uindex; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE UNIQUE INDEX league_team_participation_id_uindex ON public.league_team_participation USING btree (id);


--
-- Name: league_team_participation_team_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX league_team_participation_team_id_index ON public.league_team_participation USING btree (team_id);


--
-- Name: league_weight_class_id_uindex; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE UNIQUE INDEX league_weight_class_id_uindex ON public.league_weight_class USING btree (id);


--
-- Name: league_weight_class_league_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX league_weight_class_league_id_index ON public.league_weight_class USING btree (league_id);


--
-- Name: league_weight_class_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX league_weight_class_organization_id_index ON public.league_weight_class USING btree (organization_id);


--
-- Name: league_weight_class_weight_class_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX league_weight_class_weight_class_id_index ON public.league_weight_class USING btree (weight_class_id);


--
-- Name: membership_club_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX membership_club_id_index ON public.membership USING btree (club_id);


--
-- Name: membership_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX membership_organization_id_index ON public.membership USING btree (organization_id);


--
-- Name: organization_parent_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX organization_parent_id_index ON public.organization USING btree (parent_id);


--
-- Name: person_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX person_organization_id_index ON public.person USING btree (organization_id);


--
-- Name: secured_user_person_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX secured_user_person_id_index ON public.secured_user USING btree (person_id);


--
-- Name: team_club_affiliation_club_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_club_affiliation_club_id_index ON public.team_club_affiliation USING btree (club_id);


--
-- Name: team_lineup_membership_membership_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_lineup_membership_membership_id_index ON public.team_lineup_membership USING btree (membership_id);


--
-- Name: team_lineup_participation_membership_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_lineup_participation_membership_id_index ON public.team_lineup_participation USING btree (membership_id);


--
-- Name: team_lineup_participation_weight_class_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_lineup_participation_weight_class_id_index ON public.team_lineup_participation USING btree (weight_class_id);


--
-- Name: team_lineup_team_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_lineup_team_id_index ON public.team_lineup USING btree (team_id);


--
-- Name: team_match_bout_bout_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_bout_bout_id_index ON public.team_match_bout USING btree (bout_id);


--
-- Name: team_match_bout_id_uindex; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE UNIQUE INDEX team_match_bout_id_uindex ON public.team_match_bout USING btree (id);


--
-- Name: team_match_bout_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_bout_organization_id_index ON public.team_match_bout USING btree (organization_id);


--
-- Name: team_match_bout_team_match_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_bout_team_match_id_index ON public.team_match_bout USING btree (team_match_id);


--
-- Name: team_match_bout_weight_class_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_bout_weight_class_id_index ON public.team_match_bout USING btree (weight_class_id);


--
-- Name: team_match_guest_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_guest_id_index ON public.team_match USING btree (guest_id);


--
-- Name: team_match_home_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_home_id_index ON public.team_match USING btree (home_id);


--
-- Name: team_match_league_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_league_id_index ON public.team_match USING btree (league_id);


--
-- Name: team_match_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_organization_id_index ON public.team_match USING btree (organization_id);


--
-- Name: team_match_person_person_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_person_person_id_index ON public.team_match_person USING btree (person_id);


--
-- Name: team_match_person_team_match_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_match_person_team_match_id_index ON public.team_match_person USING btree (team_match_id);


--
-- Name: team_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX team_organization_id_index ON public.team USING btree (organization_id);


--
-- Name: user_permission_club_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX user_permission_club_id_index ON public.user_permission USING btree (club_id);


--
-- Name: user_permission_competition_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX user_permission_competition_id_index ON public.user_permission USING btree (competition_id);


--
-- Name: user_permission_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX user_permission_organization_id_index ON public.user_permission USING btree (organization_id);


--
-- Name: user_permission_team_match_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX user_permission_team_match_id_index ON public.user_permission USING btree (team_match_id);


--
-- Name: wrestling_event_organization_id_index; Type: INDEX; Schema: public; Owner: wrestling
--

CREATE INDEX wrestling_event_organization_id_index ON public.wrestling_event USING btree (organization_id);


--
-- Name: age_category age_category_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.age_category
    ADD CONSTRAINT age_category_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id) ON DELETE CASCADE;


--
-- Name: athlete_bout_state athlete_bout_state_membership_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.athlete_bout_state
    ADD CONSTRAINT athlete_bout_state_membership_id_fk FOREIGN KEY (membership_id) REFERENCES public.membership(id) ON DELETE CASCADE;


--
-- Name: bout_action bout_action_bout_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_action
    ADD CONSTRAINT bout_action_bout_id_fk FOREIGN KEY (bout_id) REFERENCES public.bout(id) ON DELETE CASCADE;


--
-- Name: bout bout_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout
    ADD CONSTRAINT bout_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: bout bout_participant_state_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout
    ADD CONSTRAINT bout_participant_state_id_fk FOREIGN KEY (red_id) REFERENCES public.athlete_bout_state(id) ON DELETE SET NULL;


--
-- Name: bout bout_participant_state_id_fk_2; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout
    ADD CONSTRAINT bout_participant_state_id_fk_2 FOREIGN KEY (blue_id) REFERENCES public.athlete_bout_state(id) ON DELETE SET NULL;


--
-- Name: bout_result_rule bout_result_rule_bout_config_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.bout_result_rule
    ADD CONSTRAINT bout_result_rule_bout_config_id_fk FOREIGN KEY (bout_config_id) REFERENCES public.bout_config(id) ON DELETE CASCADE;


--
-- Name: club club_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.club
    ADD CONSTRAINT club_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: competition_age_category competition_age_category_age_category_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_age_category
    ADD CONSTRAINT competition_age_category_age_category_id_fk FOREIGN KEY (age_category_id) REFERENCES public.age_category(id) ON DELETE CASCADE;


--
-- Name: competition_age_category competition_age_category_competition_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_age_category
    ADD CONSTRAINT competition_age_category_competition_id_fk FOREIGN KEY (competition_id) REFERENCES public.competition(id) ON DELETE CASCADE;


--
-- Name: competition_bout competition_bout_bout_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_bout
    ADD CONSTRAINT competition_bout_bout_id_fk FOREIGN KEY (bout_id) REFERENCES public.bout(id) ON DELETE CASCADE;


--
-- Name: competition_bout competition_bout_competition_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_bout
    ADD CONSTRAINT competition_bout_competition_id_fk FOREIGN KEY (competition_id) REFERENCES public.competition(id) ON DELETE CASCADE;


--
-- Name: competition_bout competition_bout_competition_weight_category_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_bout
    ADD CONSTRAINT competition_bout_competition_weight_category_id_fk FOREIGN KEY (weight_category_id) REFERENCES public.competition_weight_category(id);


--
-- Name: competition competition_bout_config_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition
    ADD CONSTRAINT competition_bout_config_id_fk FOREIGN KEY (bout_config_id) REFERENCES public.bout_config(id);


--
-- Name: competition_lineup competition_lineup_club_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup
    ADD CONSTRAINT competition_lineup_club_id_fk FOREIGN KEY (club_id) REFERENCES public.club(id) ON DELETE CASCADE;


--
-- Name: competition_lineup competition_lineup_competition_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup
    ADD CONSTRAINT competition_lineup_competition_id_fk FOREIGN KEY (competition_id) REFERENCES public.competition(id) ON DELETE CASCADE;


--
-- Name: competition_lineup_membership competition_lineup_membership_competition_lineup_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup_membership
    ADD CONSTRAINT competition_lineup_membership_competition_lineup_id_fk FOREIGN KEY (competition_lineup_id) REFERENCES public.competition_lineup(id) ON DELETE CASCADE;


--
-- Name: competition_lineup_membership competition_lineup_membership_membership_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_lineup_membership
    ADD CONSTRAINT competition_lineup_membership_membership_id_fk FOREIGN KEY (membership_id) REFERENCES public.membership(id) ON DELETE CASCADE;


--
-- Name: competition competition_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition
    ADD CONSTRAINT competition_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: competition_participation competition_participation_competition_lineup_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_participation
    ADD CONSTRAINT competition_participation_competition_lineup_id_fk FOREIGN KEY (competition_lineup_id) REFERENCES public.competition_lineup(id) ON DELETE CASCADE;


--
-- Name: competition_participation competition_participation_membership_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_participation
    ADD CONSTRAINT competition_participation_membership_id_fk FOREIGN KEY (membership_id) REFERENCES public.membership(id) ON DELETE CASCADE;


--
-- Name: competition_participation competition_participation_weight_category_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_participation
    ADD CONSTRAINT competition_participation_weight_category_id_fk FOREIGN KEY (weight_category_id) REFERENCES public.competition_weight_category(id);


--
-- Name: competition_person competition_person_competition_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_person
    ADD CONSTRAINT competition_person_competition_id_fk FOREIGN KEY (competition_id) REFERENCES public.competition(id) ON DELETE CASCADE;


--
-- Name: competition_system_affiliation competition_system_affiliation_competition_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_system_affiliation
    ADD CONSTRAINT competition_system_affiliation_competition_id_fk FOREIGN KEY (competition_id) REFERENCES public.competition(id);


--
-- Name: competition_system_phase competition_system_phase_affiliation_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_system_phase
    ADD CONSTRAINT competition_system_phase_affiliation_id_fk FOREIGN KEY (competition_system_affiliation_id) REFERENCES public.competition_system_affiliation(id);


--
-- Name: competition_weight_category competition_weight_category_competition_age_category_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_weight_category
    ADD CONSTRAINT competition_weight_category_competition_age_category_id_fk FOREIGN KEY (competition_age_category_id) REFERENCES public.competition_age_category(id) ON DELETE CASCADE;


--
-- Name: competition_weight_category competition_weight_category_competition_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_weight_category
    ADD CONSTRAINT competition_weight_category_competition_id_fk FOREIGN KEY (competition_id) REFERENCES public.competition(id) ON DELETE CASCADE;


--
-- Name: competition_weight_category competition_weight_category_cs_affiliation_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_weight_category
    ADD CONSTRAINT competition_weight_category_cs_affiliation_id_fk FOREIGN KEY (competition_system_affiliation_id) REFERENCES public.competition_system_affiliation(id);


--
-- Name: competition_weight_category competition_weight_category_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_weight_category
    ADD CONSTRAINT competition_weight_category_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: competition_weight_category competition_weight_category_weight_class_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_weight_category
    ADD CONSTRAINT competition_weight_category_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class(id);


--
-- Name: division division_bout_config_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division
    ADD CONSTRAINT division_bout_config_id_fk FOREIGN KEY (bout_config_id) REFERENCES public.bout_config(id);


--
-- Name: division division_division_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division
    ADD CONSTRAINT division_division_id_fk FOREIGN KEY (parent_id) REFERENCES public.division(id);


--
-- Name: division division_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division
    ADD CONSTRAINT division_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: division_weight_class division_weight_class_division_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division_weight_class
    ADD CONSTRAINT division_weight_class_division_id_fk FOREIGN KEY (division_id) REFERENCES public.division(id) ON DELETE CASCADE;


--
-- Name: division_weight_class division_weight_class_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division_weight_class
    ADD CONSTRAINT division_weight_class_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: division_weight_class division_weight_class_weight_class_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.division_weight_class
    ADD CONSTRAINT division_weight_class_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class(id);


--
-- Name: competition_person event_person_person_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.competition_person
    ADD CONSTRAINT event_person_person_id_fk FOREIGN KEY (person_id) REFERENCES public.person(id) ON DELETE CASCADE;


--
-- Name: image image_created_by_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.image
    ADD CONSTRAINT image_created_by_fk FOREIGN KEY (created_by) REFERENCES public.secured_user(id) ON DELETE SET NULL;


--
-- Name: league league_division_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league
    ADD CONSTRAINT league_division_id_fk FOREIGN KEY (division_id) REFERENCES public.division(id);


--
-- Name: league league_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league
    ADD CONSTRAINT league_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: league_team_participation league_team_participation_league_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_team_participation
    ADD CONSTRAINT league_team_participation_league_id_fk FOREIGN KEY (league_id) REFERENCES public.league(id) ON DELETE CASCADE;


--
-- Name: league_team_participation league_team_participation_team_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_team_participation
    ADD CONSTRAINT league_team_participation_team_id_fk FOREIGN KEY (team_id) REFERENCES public.team(id) ON DELETE CASCADE;


--
-- Name: league_weight_class league_weight_class_league_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_weight_class
    ADD CONSTRAINT league_weight_class_league_id_fk FOREIGN KEY (league_id) REFERENCES public.league(id) ON DELETE CASCADE;


--
-- Name: league_weight_class league_weight_class_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_weight_class
    ADD CONSTRAINT league_weight_class_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: league_weight_class league_weight_class_weight_class_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.league_weight_class
    ADD CONSTRAINT league_weight_class_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class(id);


--
-- Name: membership membership_club_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_club_id_fk FOREIGN KEY (club_id) REFERENCES public.club(id);


--
-- Name: membership membership_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: membership membership_person_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_person_id_fk FOREIGN KEY (person_id) REFERENCES public.person(id) ON DELETE CASCADE;


--
-- Name: organization organization_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.organization
    ADD CONSTRAINT organization_organization_id_fk FOREIGN KEY (parent_id) REFERENCES public.organization(id);


--
-- Name: team_lineup_participation participation_lineup_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_participation
    ADD CONSTRAINT participation_lineup_id_fk FOREIGN KEY (lineup_id) REFERENCES public.team_lineup(id);


--
-- Name: person person_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.person
    ADD CONSTRAINT person_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: team_club_affiliation team_club_affiliation_club_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_club_affiliation
    ADD CONSTRAINT team_club_affiliation_club_id_fk FOREIGN KEY (club_id) REFERENCES public.club(id);


--
-- Name: team_club_affiliation team_club_affiliation_team_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_club_affiliation
    ADD CONSTRAINT team_club_affiliation_team_id_fk FOREIGN KEY (team_id) REFERENCES public.team(id);


--
-- Name: team_lineup_membership team_lineup_membership_membership_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_membership
    ADD CONSTRAINT team_lineup_membership_membership_id_fk FOREIGN KEY (membership_id) REFERENCES public.membership(id) ON DELETE CASCADE;


--
-- Name: team_lineup_membership team_lineup_membership_team_lineup_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_membership
    ADD CONSTRAINT team_lineup_membership_team_lineup_id_fk FOREIGN KEY (lineup_id) REFERENCES public.team_lineup(id) ON DELETE CASCADE;


--
-- Name: team_lineup_participation team_lineup_participation_membership_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_participation
    ADD CONSTRAINT team_lineup_participation_membership_id_fk FOREIGN KEY (membership_id) REFERENCES public.membership(id) ON DELETE CASCADE;


--
-- Name: team_lineup_participation team_lineup_participation_weight_class_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup_participation
    ADD CONSTRAINT team_lineup_participation_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class(id);


--
-- Name: team_lineup team_lineup_team_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_lineup
    ADD CONSTRAINT team_lineup_team_id_fk FOREIGN KEY (team_id) REFERENCES public.team(id);


--
-- Name: team_match_bout team_match_bout_bout_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_bout
    ADD CONSTRAINT team_match_bout_bout_id_fk FOREIGN KEY (bout_id) REFERENCES public.bout(id) ON DELETE CASCADE;


--
-- Name: team_match_bout team_match_bout_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_bout
    ADD CONSTRAINT team_match_bout_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: team_match_bout team_match_bout_team_match_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_bout
    ADD CONSTRAINT team_match_bout_team_match_id_fk FOREIGN KEY (team_match_id) REFERENCES public.team_match(id) ON DELETE CASCADE;


--
-- Name: team_match_bout team_match_bout_weight_class_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_bout
    ADD CONSTRAINT team_match_bout_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class(id);


--
-- Name: team_match team_match_league_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match
    ADD CONSTRAINT team_match_league_id_fk FOREIGN KEY (league_id) REFERENCES public.league(id) ON DELETE CASCADE;


--
-- Name: team_match team_match_lineup_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match
    ADD CONSTRAINT team_match_lineup_id_fk FOREIGN KEY (home_id) REFERENCES public.team_lineup(id) ON DELETE CASCADE;


--
-- Name: team_match team_match_lineup_id_fk_2; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match
    ADD CONSTRAINT team_match_lineup_id_fk_2 FOREIGN KEY (guest_id) REFERENCES public.team_lineup(id);


--
-- Name: team_match team_match_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match
    ADD CONSTRAINT team_match_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: team_match_person team_match_person_person_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_person
    ADD CONSTRAINT team_match_person_person_id_fk FOREIGN KEY (person_id) REFERENCES public.person(id);


--
-- Name: team_match_person team_match_person_team_match_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team_match_person
    ADD CONSTRAINT team_match_person_team_match_id_fk FOREIGN KEY (team_match_id) REFERENCES public.team_match(id) ON DELETE CASCADE;


--
-- Name: team team_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.team
    ADD CONSTRAINT team_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: user_permission user_permission_club_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission
    ADD CONSTRAINT user_permission_club_id_fk FOREIGN KEY (club_id) REFERENCES public.club(id) ON DELETE CASCADE;


--
-- Name: user_permission user_permission_competition_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission
    ADD CONSTRAINT user_permission_competition_id_fk FOREIGN KEY (competition_id) REFERENCES public.competition(id) ON DELETE CASCADE;


--
-- Name: user_permission user_permission_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission
    ADD CONSTRAINT user_permission_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id) ON DELETE CASCADE;


--
-- Name: user_permission user_permission_team_match_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission
    ADD CONSTRAINT user_permission_team_match_id_fk FOREIGN KEY (team_match_id) REFERENCES public.team_match(id) ON DELETE CASCADE;


--
-- Name: user_permission user_permission_user_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.user_permission
    ADD CONSTRAINT user_permission_user_id_fk FOREIGN KEY (user_id) REFERENCES public.secured_user(id) ON DELETE CASCADE;


--
-- Name: secured_user user_person_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.secured_user
    ADD CONSTRAINT user_person_id_fk FOREIGN KEY (person_id) REFERENCES public.person(id) ON DELETE CASCADE;


--
-- Name: wrestling_event wrestling_event_organization_id_fk; Type: FK CONSTRAINT; Schema: public; Owner: wrestling
--

ALTER TABLE ONLY public.wrestling_event
    ADD CONSTRAINT wrestling_event_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization(id);


--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: wrestling
--

REVOKE USAGE ON SCHEMA public FROM PUBLIC;


--
-- PostgreSQL database dump complete
--

\unrestrict rj1KlYFjAnYrUl3CtmhssGGgJGmfLnhJTSwPwKHWgd75eX8RAutUsby113hsOWi

