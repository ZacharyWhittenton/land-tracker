-- Land tracker shared map: paste into Supabase → SQL Editor → Run.
-- 1. Change the emails on the last line to you and your friends.

create table if not exists members (email text primary key);
create table if not exists features (
  id text primary key,
  data jsonb not null,          -- one parcel or waypoint, as a GeoJSON feature
  rev text,                     -- lets each device skip its own changes coming back
  updated_by text default (auth.jwt() ->> 'email'),
  updated_at timestamptz default now()
);

alter table members enable row level security;
alter table features enable row level security;

-- Only people on the member list can read or change anything.
create or replace function is_member() returns boolean language sql security definer stable as
$$ select exists (select 1 from members where lower(email) = lower(auth.jwt() ->> 'email')) $$;

drop policy if exists "members read" on members;
create policy "members read" on members for select to authenticated using (is_member());
drop policy if exists "members use map" on features;
create policy "members use map" on features for all to authenticated using (is_member()) with check (is_member());

-- Live updates
alter publication supabase_realtime add table features;

-- Who can use the map (add more anytime with another insert):
insert into members (email) values ('you@example.com'), ('friend@example.com') on conflict do nothing;
