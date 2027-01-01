-- Uploaded images, which are referenced by the image_uri of an entity, e.g. a club or a person.
CREATE TABLE public.image (
    hash character varying(64) NOT NULL,
    mime_type character varying(127) NOT NULL,
    data bytea NOT NULL,
    file_name character varying(255),
    created_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT image_pk PRIMARY KEY (hash),
    CONSTRAINT image_created_by_fk FOREIGN KEY (created_by) REFERENCES public.secured_user (id) ON DELETE SET NULL
);

CREATE INDEX image_created_by_index ON public.image USING btree (created_by);
