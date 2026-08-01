/*
 * Copyright (c) 2026 Chris Zenzel <christopher@cdz.one>
 *
 * Site: https://cdz.one
 *
 * Modified: 2026-07-31
 */
#include "config.h"
#include <assert.h>
#include <dirent.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include "init.h"
#include "globals.h"
#include "internet_ingest/module.h"

static void test_registry(void);
static void test_default_state(void);
static void test_handoff_format(void);
static void test_state_roundtrip(void);
static void test_recursive_poll(void);
static void test_nexrad_goes_poll(void);
static void make_dir(const char *path);
static void make_path(const char *path);
static void join_path(char *buffer, size_t buffer_size, const char *a,
  const char *b);
static void write_file(const char *path, const char *content);
static int directory_contains_name(const char *path, const char *needle);
static void remove_directory_contents(const char *path);
static void remove_path_chain(const char *path, const char *stop);

int main(void){
  init_globals();
  test_registry();
  test_default_state();
  test_handoff_format();
  test_state_roundtrip();
  test_recursive_poll();
  test_nexrad_goes_poll();
  puts("internet_ingest tests passed");
  return(0);
}

static void test_registry(void){
  size_t n = internet_ingest_source_count();
  const struct internet_ingest_source_desc *desc;

  assert(n == 24);
  desc = internet_ingest_source_desc_at(0);
  assert(desc != NULL);
  assert(strcmp(desc->name, "tgftp-climate") == 0);
  desc = internet_ingest_source_desc_at(14);
  assert(desc != NULL);
  assert(strcmp(desc->name, "tgftp-watches-warnings") == 0);
  desc = internet_ingest_source_desc_at(15);
  assert(desc != NULL);
  assert(strcmp(desc->name, "weather-gov-alerts") == 0);
  desc = internet_ingest_source_desc_at(23);
  assert(desc != NULL);
  assert(strcmp(desc->name, "eemwin-ftp") == 0);
  assert(desc->default_enabled == 1);
}

static void test_default_state(void){
  size_t i;
  const struct internet_ingest_source_state *state;

  assert(internet_ingest_init() == 0);
  for(i = 0; i < internet_ingest_source_count(); ++i){
    state = internet_ingest_source_state_at(i);
    assert(state != NULL);
    assert(state->enabled == 1);
  }
  internet_ingest_cleanup();
}

static void test_handoff_format(void){
  char buffer[512];
  int n;

  n = internet_ingest_format_handoff(buffer, sizeof(buffer),
	  17, 1, 2, 3, 4, "sample.txt", "/tmp/sample.txt");
  assert(n > 0);
  assert(strncmp(buffer, "17 1 2 3 4 sample.txt /tmp/sample.txt\n", n) == 0);
}

static void test_state_roundtrip(void){
  char template[] = "/tmp/nbsp-ingest-state-XXXXXX";
  int fd;
  char path[256];
  const struct internet_ingest_source_state *state;

  fd = mkstemp(template);
  assert(fd != -1);
  close(fd);
  strncpy(path, template, sizeof(path));
  path[sizeof(path) - 1] = '\0';

  assert(internet_ingest_state_save(path) == 0);
  state = internet_ingest_source_state_at(0);
  assert(state != NULL);
  assert(internet_ingest_state_load(path) == 0);
  unlink(path);
}

static void test_recursive_poll(void){
  char root_template[] = "/tmp/nbsp-ingest-root-XXXXXX";
  char outbox_root[512];
  char inbox_root[512];
  char forecasts_root[512];
  char zone_root[512];
  char state_path[512];
  char fifo_path[512];
  char nested_dir[512];
  char input_path[1024];
  char outbox_dir[512];
  char *root;
  const struct internet_ingest_source_state *state;

  root = mkdtemp(root_template);
  assert(root != NULL);

  snprintf(inbox_root, sizeof(inbox_root), "%s/inbox", root);
  snprintf(outbox_root, sizeof(outbox_root), "%s/outbox", root);
  snprintf(forecasts_root, sizeof(forecasts_root), "%s/inbox/forecasts", root);
  snprintf(zone_root, sizeof(zone_root), "%s/inbox/forecasts/zone", root);
  snprintf(state_path, sizeof(state_path), "%s/state.tsv", root);
  snprintf(fifo_path, sizeof(fifo_path), "%s/ingest.fifo", root);
  snprintf(nested_dir, sizeof(nested_dir), "%s/inbox/forecasts/zone/nc", root);
  snprintf(input_path, sizeof(input_path), "%s/ncz001.txt", nested_dir);
  snprintf(outbox_dir, sizeof(outbox_dir), "%s/outbox/tgftp-forecasts", root);

  make_dir(inbox_root);
  make_dir(forecasts_root);
  make_dir(zone_root);
  make_dir(nested_dir);
  write_file(input_path, "sample forecast text\n");

  g.internet_ingest_enable = 1;
  g.internet_ingest_root = strdup(root);
  g.internet_ingest_statefile = strdup(state_path);
  g.internet_ingest_fifo = strdup(fifo_path);
  g.internet_ingest_tgftp_families = strdup("forecasts");

  assert(internet_ingest_init() == 0);
  assert(internet_ingest_poll_once() == 0);
  state = internet_ingest_source_state_at(1);
  assert(state != NULL);
  assert(state->seq_number == 1);
  assert(directory_contains_name(outbox_dir, "ncz001.txt") == 1);

  internet_ingest_cleanup();
  remove_directory_contents(outbox_dir);
  unlink(input_path);
  unlink(state_path);
  unlink(fifo_path);
  rmdir(nested_dir);
  rmdir(zone_root);
  rmdir(forecasts_root);
  rmdir(inbox_root);
  rmdir(outbox_dir);
  rmdir(outbox_root);
  rmdir(root);
}

static void test_nexrad_goes_poll(void){
  char root_template[] = "/tmp/nbsp-ingest-radar-XXXXXX";
  char root_path[512];
  char state_path[512];
  char fifo_path[512];
  char alerts_dir[512];
  char goes_dir[512];
  char goes_star_dir[512];
  char l2_dir[512];
  char l3_dir[512];
  char alerts_file[512];
  char goes_file[512];
  char goes_star_file[512];
  char l2_file[512];
  char l3_file[512];
  char alerts_outbox[512];
  char goes_outbox[512];
  char goes_star_outbox[512];
  char l2_outbox[512];
  char l3_outbox[512];
  char outbox_root[512];
  const struct internet_ingest_source_state *state;
  char *root;

  root = mkdtemp(root_template);
  assert(root != NULL);

  strncpy(root_path, root, sizeof(root_path));
  root_path[sizeof(root_path) - 1] = '\0';
  join_path(state_path, sizeof(state_path), root_path, "state.tsv");
  join_path(fifo_path, sizeof(fifo_path), root_path, "ingest.fifo");
  join_path(alerts_dir, sizeof(alerts_dir), root_path, "inbox/alerts");
  join_path(goes_dir, sizeof(goes_dir), root_path, "inbox/goes");
  join_path(goes_star_dir, sizeof(goes_star_dir), root_path, "inbox/goes/star");
  join_path(l2_dir, sizeof(l2_dir), root_path,
	    "inbox/radar/nexrad_level2/KTLX");
  join_path(l3_dir, sizeof(l3_dir), root_path,
	    "inbox/SL.us008001/DF.of/DC.radar/DS.p19/SI.KTLX");
  join_path(alerts_file, sizeof(alerts_file), alerts_dir, "alerts.json");
  join_path(goes_file, sizeof(goes_file), goes_dir, "goes.bin");
  join_path(goes_star_file, sizeof(goes_star_file), goes_star_dir, "goes.tif");
  join_path(l2_file, sizeof(l2_file), l2_dir, "level2.bz2");
  join_path(l3_file, sizeof(l3_file), l3_dir, "sn.last");
  join_path(alerts_outbox, sizeof(alerts_outbox), root_path,
	    "outbox/weather-gov-alerts");
  join_path(outbox_root, sizeof(outbox_root), root_path, "outbox");
  join_path(goes_outbox, sizeof(goes_outbox), root_path, "outbox/goes-s3");
  join_path(goes_star_outbox, sizeof(goes_star_outbox), root_path,
	    "outbox/goes-star-tiff");
  join_path(l2_outbox, sizeof(l2_outbox), root_path, "outbox/nexrad-l2-s3");
  join_path(l3_outbox, sizeof(l3_outbox), root_path, "outbox/nexrad-l3-s3");

  make_path(alerts_dir);
  make_path(goes_dir);
  make_path(goes_star_dir);
  make_path(l2_dir);
  make_path(l3_dir);
  write_file(alerts_file, "{\"type\":\"Alert\"}\n");
  write_file(goes_star_file, "GOES TIFF\n");
  sleep(1);
  write_file(goes_file, "GOES data\n");
  write_file(l2_file, "NEXRAD L2\n");
  write_file(l3_file, "NEXRAD L3\n");

  g.internet_ingest_enable = 1;
  g.internet_ingest_root = strdup(root_path);
  g.internet_ingest_statefile = strdup(state_path);
  g.internet_ingest_fifo = strdup(fifo_path);
  g.internet_ingest_tgftp_families = strdup("all");

  assert(internet_ingest_init() == 0);
  assert(internet_ingest_poll_once() == 0);

  state = internet_ingest_source_state_at(15);
  assert(state != NULL);
  assert(state->seq_number == 1);
  state = internet_ingest_source_state_at(17);
  assert(state != NULL);
  assert(state->seq_number == 1);
  state = internet_ingest_source_state_at(18);
  assert(state != NULL);
  assert(state->seq_number == 1);
  state = internet_ingest_source_state_at(19);
  assert(state != NULL);
  assert(state->seq_number == 1);
  state = internet_ingest_source_state_at(20);
  assert(state != NULL);
  assert(state->seq_number == 1);

  assert(directory_contains_name(alerts_outbox, "alerts.json") == 1);
  assert(directory_contains_name(goes_outbox, "goes") == 1);
  assert(directory_contains_name(goes_star_outbox, "goes.tif") == 1);
  assert(directory_contains_name(l2_outbox, "level2.bz2") == 1);
  assert(directory_contains_name(l3_outbox, "sn.last") == 1);

  internet_ingest_cleanup();
  remove_directory_contents(alerts_outbox);
  remove_directory_contents(goes_outbox);
  remove_directory_contents(goes_star_outbox);
  remove_directory_contents(l2_outbox);
  remove_directory_contents(l3_outbox);
  unlink(alerts_file);
  unlink(goes_file);
  unlink(goes_star_file);
  unlink(l2_file);
  unlink(l3_file);
  unlink(state_path);
  unlink(fifo_path);
  remove_path_chain(l3_dir, root_path);
  remove_path_chain(l2_dir, root_path);
  remove_path_chain(goes_star_dir, root_path);
  remove_path_chain(goes_dir, root_path);
  remove_path_chain(alerts_dir, root_path);
  rmdir(l3_outbox);
  rmdir(l2_outbox);
  rmdir(goes_star_outbox);
  rmdir(goes_outbox);
  rmdir(alerts_outbox);
  rmdir(outbox_root);
  rmdir(root_path);
}

static void make_dir(const char *path){
  if(mkdir(path, 0777) != 0)
    assert(errno == EEXIST);
}

static void make_path(const char *path){
  char buffer[512];
  char *p;

  assert(strlen(path) < sizeof(buffer));
  strncpy(buffer, path, sizeof(buffer));
  buffer[sizeof(buffer) - 1] = '\0';
  for(p = buffer + 1; *p != '\0'; ++p){
    if(*p == '/'){
      *p = '\0';
      make_dir(buffer);
      *p = '/';
    }
  }
  make_dir(buffer);
}

static void join_path(char *buffer, size_t buffer_size, const char *a,
  const char *b){
  int n;

  assert((buffer != NULL) && (buffer_size > 0));
  assert((a != NULL) && (b != NULL));
  n = snprintf(buffer, buffer_size, "%s/%s", a, b);
  assert(n >= 0);
  assert((size_t)n < buffer_size);
}

static void write_file(const char *path, const char *content){
  FILE *fp;

  fp = fopen(path, "w");
  assert(fp != NULL);
  assert(fputs(content, fp) >= 0);
  fclose(fp);
}

static int directory_contains_name(const char *path, const char *needle){
  DIR *dp;
  struct dirent *de;

  dp = opendir(path);
  if(dp == NULL)
    return(0);

  while((de = readdir(dp)) != NULL){
    if(strcmp(de->d_name, needle) == 0 || strstr(de->d_name, needle) != NULL){
      closedir(dp);
      return(1);
    }
  }

  closedir(dp);
  return(0);
}

static void remove_directory_contents(const char *path){
  DIR *dp;
  struct dirent *de;
  char entry[512];

  dp = opendir(path);
  if(dp == NULL)
    return;

  while((de = readdir(dp)) != NULL){
    if(de->d_name[0] == '.')
      continue;
    snprintf(entry, sizeof(entry), "%s/%s", path, de->d_name);
    unlink(entry);
  }

  closedir(dp);
}

static void remove_path_chain(const char *path, const char *stop){
  char buffer[512];
  char *p;

  assert(strlen(path) < sizeof(buffer));
  strncpy(buffer, path, sizeof(buffer));
  buffer[sizeof(buffer) - 1] = '\0';

  while(strcmp(buffer, stop) != 0){
    rmdir(buffer);
    p = strrchr(buffer, '/');
    if((p == NULL) || (p == buffer))
      break;
    *p = '\0';
  }
}
