/*
 * Copyright (c) 2026 Chris Zenzel <christopher@cdz.one>
 *
 * Site: https://cdz.one
 *
 * Modified: 2026-07-31
 */
#include "config.h"
#include <sys/stat.h>
#include <sys/types.h>
#include <dirent.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <pthread.h>
#include <time.h>
#include <stdint.h>
#include "globals.h"
#include "defaults.h"
#include "util.h"
#include "file.h"
#include "err.h"
#include "pack.h"
#include "packfpc.h"
#include "signal.h"
#include "internet_ingest/module.h"

#ifndef INTERNET_INGEST_NO_THREADS
#include "slave_priv.h"
#include "slavet.h"
#endif

#define INTERNET_INGEST_INBOX_DIR	"inbox"
#define INTERNET_INGEST_OUTBOX_DIR	"outbox"
#define INTERNET_INGEST_STATE_FNAME	"state.tsv"
#define INTERNET_INGEST_NAME_MAX	64
#define INTERNET_INGEST_PATH_MAX	1024
#define INTERNET_INGEST_RECORD_MAX	4096

struct ingest_runtime_st {
  int initialized;
  char *root;
  char *state_path;
  char *fifo_path;
  pthread_t poll_thread_id;
  int f_poll_thread_created;
  int quit_flag;
#ifndef INTERNET_INGEST_NO_THREADS
  struct slave_element_st reader;
  int f_reader_created;
#endif
};

struct ingest_candidate_st {
  char path[INTERNET_INGEST_PATH_MAX];
  char name[INTERNET_INGEST_NAME_MAX];
  char signature[128];
  struct stat st;
  int have_best;
};

static struct ingest_runtime_st gr = {0};

static const struct internet_ingest_source_desc g_sources[] = {
  {
    "tgftp-climate",
    "climate",
    "climate",
    "https://tgftp.nws.noaa.gov/data/climate/",
    "txt",
    1, 1, 1,
    1, 300, 0
  },
  {
    "tgftp-forecasts",
    "forecasts",
    "forecasts",
    "https://tgftp.nws.noaa.gov/data/forecasts/",
    "txt",
    1, 2, 1,
    1, 300, 0
  },
  {
    "tgftp-hurricane-products",
    "hurricane_products",
    "hurricane_products",
    "https://tgftp.nws.noaa.gov/data/hurricane_products/",
    "txt",
    1, 3, 1,
    1, 300, 0
  },
  {
    "tgftp-marine",
    "marine",
    "marine",
    "https://tgftp.nws.noaa.gov/data/marine/",
    "txt",
    1, 4, 1,
    1, 300, 0
  },
  {
    "tgftp-mcf",
    "mcf",
    "mcf",
    "https://tgftp.nws.noaa.gov/data/mcf/",
    "txt",
    1, 5, 1,
    1, 300, 0
  },
  {
    "tgftp-national-products",
    "national_products",
    "national_products",
    "https://tgftp.nws.noaa.gov/data/national_products/",
    "txt",
    1, 6, 1,
    1, 300, 0
  },
  {
    "tgftp-observations",
    "observations",
    "observations",
    "https://tgftp.nws.noaa.gov/data/observations/",
    "txt",
    1, 7, 1,
    1, 300, 0
  },
  {
    "tgftp-products",
    "products",
    "products",
    "https://tgftp.nws.noaa.gov/data/products/",
    "txt",
    1, 8, 1,
    1, 300, 0
  },
  {
    "tgftp-public-statement",
    "public_statement",
    "public_statement",
    "https://tgftp.nws.noaa.gov/data/public_statement/",
    "txt",
    1, 9, 1,
    1, 300, 0
  },
  {
    "tgftp-radar",
    "radar",
    "radar",
    "https://tgftp.nws.noaa.gov/data/radar/",
    "txt",
    1, 10, 1,
    1, 300, 0
  },
  {
    "tgftp-raw",
    "raw",
    "raw",
    "https://tgftp.nws.noaa.gov/data/raw/",
    "txt",
    1, 11, 1,
    1, 300, 0
  },
  {
    "tgftp-records",
    "records",
    "records",
    "https://tgftp.nws.noaa.gov/data/records/",
    "txt",
    1, 12, 1,
    1, 300, 0
  },
  {
    "tgftp-rfc",
    "rfc",
    "rfc",
    "https://tgftp.nws.noaa.gov/data/rfc/",
    "txt",
    1, 13, 1,
    1, 300, 0
  },
  {
    "tgftp-summaries",
    "summaries",
    "summaries",
    "https://tgftp.nws.noaa.gov/data/summaries/",
    "txt",
    1, 14, 1,
    1, 300, 0
  },
  {
    "tgftp-watches-warnings",
    "watches_warnings",
    "watches_warnings",
    "https://tgftp.nws.noaa.gov/data/watches_warnings/",
    "txt",
    1, 15, 1,
    1, 300, 0
  },
  {
    "weather-gov-alerts",
    "weather-gov",
    "alerts",
    "https://api.weather.gov/alerts/active",
    "json",
    1, 16, 1,
    1, 300, 0
  },
  {
    "metar-tgftp",
    "observations",
    "observations/metar",
    "https://tgftp.nws.noaa.gov/data/observations/metar/",
    "txt",
    1, 17, 1,
    1, 300, 0
  },
  {
    "goes-s3",
    "goes",
    "goes",
    "https://www.weather.gov/noaaport/goes_info",
    "bin",
    2, 1, 1,
    1, 300, 0
  },
  {
    "goes-star-tiff",
    "goes",
    "goes/star",
    "https://www.weather.gov/noaaport/goes_info",
    "tif",
    2, 2, 1,
    1, 300, 0
  },
  {
    "nexrad-l2-s3",
    "nexrad",
    "radar/nexrad_level2",
    "https://www.weather.gov/tg/radar",
    "bin",
    3, 1, 1,
    1, 300, 0
  },
  {
    "nexrad-l3-s3",
    "nexrad",
    "SL.us008001/DF.of/DC.radar",
    "https://tgftp.nws.noaa.gov/SL.us008001/DF.of/DC.radar/",
    "bin",
    3, 2, 1,
    1, 300, 0
  },
  {
    "mrms-s3",
    "mrms",
    "mrms",
    "https://mrms.nssl.noaa.gov/",
    "bin",
    4, 1, 1,
    1, 300, 0
  },
  {
    "uv-index-nomads",
    "nomads",
    "uv_index",
    "https://nomads.ncep.noaa.gov/",
    "txt",
    5, 1, 1,
    1, 300, 0
  },
  {
    "eemwin-ftp",
    "eemwin",
    "SL.us008001/CU.EMWIN/DF.xt/DC.gsatR",
    "https://tgftp.nws.noaa.gov/SL.us008001/CU.EMWIN/DF.xt/DC.gsatR/",
    "txt",
    6, 1, 1,
    1, 300, 0
  },
};

static struct internet_ingest_source_state g_state[sizeof(g_sources) /
	sizeof(g_sources[0])];

static int ingest_runtime_prepare(void);
static void ingest_runtime_destroy(void);
static int ingest_make_dirs(void);
static int ingest_start_reader(void);
static void ingest_stop_reader(void);
static int ingest_start_thread(void);
static void ingest_stop_thread(void);
static void *ingest_thread_main(void *arg);
static int ingest_poll_source(size_t index);
static int ingest_source_input_path(size_t index, char *buffer,
	size_t buffer_size);
static int ingest_source_output_dir(size_t index, char *buffer,
	size_t buffer_size);
static int ingest_source_output_path(size_t index, const char *source_name,
	char *buffer, size_t buffer_size);
static int ingest_file_signature(const char *path, const char *name,
	char *signature, size_t signature_size, unsigned long long *mtime,
	unsigned long long *size);
static int ingest_find_latest_file(size_t index, char *path, size_t path_size,
	char *name, size_t name_size, char *signature, size_t signature_size);
static int ingest_scan_directory(const char *dir,
	struct ingest_candidate_st *best);
static int ingest_read_file(const char *path, unsigned char **payload,
	size_t *payload_size);
static int ingest_write_fd(int fd, const void *buffer, size_t size);
static int ingest_write_record(size_t source_index, const char *fname,
	const char *fpath, unsigned int seq_number);
static void ingest_set_default_state(void);
static int ingest_state_enabled_from_config(size_t index);
static int ingest_build_timestamp(char *buffer, size_t buffer_size);
static int ingest_build_output_name(char *buffer, size_t buffer_size,
	const char *timestamp, unsigned int seq_number,
	const char *source_name, const char *suffix);
static int ingest_parse_signature(const char *signature,
	unsigned long long *mtime, unsigned long long *size);
static void ingest_sanitize_component(char *buffer);
static int ingest_path_join(char *buffer, size_t buffer_size, const char *a,
	const char *b);
static int ingest_tgftp_family_enabled(const char *family);

size_t internet_ingest_source_count(void){
  return(sizeof(g_sources) / sizeof(g_sources[0]));
}

const struct internet_ingest_source_desc *internet_ingest_source_desc_at(
	size_t index){
  if(index >= internet_ingest_source_count())
    return(NULL);

  return(&g_sources[index]);
}

const struct internet_ingest_source_state *internet_ingest_source_state_at(
	size_t index){
  if(index >= internet_ingest_source_count())
    return(NULL);

  return(&g_state[index]);
}

int internet_ingest_init(void){
  int status = 0;

  if(gr.initialized == 1)
    return(0);

  ingest_set_default_state();

  if(valid_str(g.internet_ingest_statefile) &&
     file_exists(g.internet_ingest_statefile) == 0){
    status = internet_ingest_state_load(g.internet_ingest_statefile);
    if(status != 0)
      return(status);
  }

  gr.initialized = 1;
  return(0);
}

void internet_ingest_cleanup(void){
  if(gr.initialized == 0)
    return;

  internet_ingest_kill();
  ingest_runtime_destroy();
  gr.initialized = 0;
}

int internet_ingest_spawn(void){
  int status = 0;

  if((gr.initialized == 0) || (g.internet_ingest_enable == 0))
    return(0);

  if(valid_str(g.internet_ingest_root) == 0 ||
     valid_str(g.internet_ingest_statefile) == 0 ||
     valid_str(g.internet_ingest_fifo) == 0)
    return(-1);

  status = ingest_runtime_prepare();
  if(status != 0)
    return(status);

#ifndef INTERNET_INGEST_NO_THREADS
  status = ingest_start_reader();
  if(status == 0)
    status = ingest_start_thread();
  if(status != 0)
    internet_ingest_kill();
#endif

  return(status);
}

void internet_ingest_kill(void){
#ifndef INTERNET_INGEST_NO_THREADS
  ingest_stop_thread();
  ingest_stop_reader();
#else
  gr.quit_flag = 1;
#endif
}

int internet_ingest_poll_once(void){
  size_t i;
  int status = 0;

  if((gr.initialized == 0) || (g.internet_ingest_enable == 0))
    return(0);

  for(i = 0; i < internet_ingest_source_count(); ++i){
    if(g_state[i].enabled == 0)
      continue;

    status = ingest_poll_source(i);
    if(status < 0)
      break;
  }

  return(status);
}

int internet_ingest_state_save(const char *path){
  FILE *fp;
  size_t i;

  if(valid_str((char*)path) == 0)
    return(-1);

  fp = fopen(path, "w");
  if(fp == NULL)
    return(-1);

  for(i = 0; i < internet_ingest_source_count(); ++i){
    fprintf(fp, "%s\t%d\t%llu\t%llu\t%u\t%lld\t%s\n",
      g_sources[i].name,
      g_state[i].enabled,
      g_state[i].cursor_mtime,
      g_state[i].cursor_size,
      g_state[i].seq_number,
      (long long)g_state[i].last_polled,
      g_state[i].cursor);
  }

  fclose(fp);
  return(0);
}

int internet_ingest_state_load(const char *path){
  FILE *fp;
  char line[512];
  char name[128];
  char cursor[128];
  int enabled;
  unsigned long long mtime;
  unsigned long long size;
  unsigned int seq;
  long long last_polled;
  size_t i;

  if(valid_str((char*)path) == 0)
    return(-1);

  fp = fopen(path, "r");
  if(fp == NULL)
    return(-1);

  while(fgets(line, sizeof(line), fp) != NULL){
    cursor[0] = '\0';
    if(sscanf(line, "%127[^\t]\t%d\t%llu\t%llu\t%u\t%lld\t%127[^\n]",
	      name, &enabled, &mtime, &size, &seq, &last_polled, cursor) < 6)
      continue;

    for(i = 0; i < internet_ingest_source_count(); ++i){
      if(strcmp(name, g_sources[i].name) == 0){
        g_state[i].enabled = enabled;
        g_state[i].cursor_mtime = mtime;
        g_state[i].cursor_size = size;
        g_state[i].seq_number = seq;
        g_state[i].last_polled = (time_t)last_polled;
        if(cursor[0] != '\0'){
          strncpy(g_state[i].cursor, cursor, sizeof(g_state[i].cursor));
          g_state[i].cursor[sizeof(g_state[i].cursor) - 1] = '\0';
        }else{
          snprintf(g_state[i].cursor, sizeof(g_state[i].cursor),
		   "%llu:%llu", mtime, size);
        }
        break;
      }
    }
  }

  fclose(fp);
  return(0);
}

int internet_ingest_emit_payload(size_t source_index, const char *source_name,
	const char *payload, size_t payload_size, const char *cursor_tag){
  char output_path[INTERNET_INGEST_PATH_MAX];
  char timestamp[32];
  char fname[INTERNET_INGEST_NAME_MAX];
  FILE *fp;
  int status = 0;
  unsigned int seq_number;
  time_t now;
  unsigned long long mtime = 0;
  unsigned long long size = 0;

  if(source_index >= internet_ingest_source_count())
    return(-1);

  if((payload == NULL) && (payload_size != 0))
    return(-1);

  if((gr.initialized == 0) || (g.internet_ingest_enable == 0))
    return(0);

  if(ingest_source_output_path(source_index, source_name, output_path,
			       sizeof(output_path)) != 0)
    return(-1);

  fp = fopen(output_path, "wb");
  if(fp == NULL)
    return(-1);

  if((payload_size > 0) &&
     (fwrite(payload, 1, payload_size, fp) != payload_size)){
    status = -1;
  }
  fclose(fp);
  if(status != 0)
    return(status);

  now = time(NULL);
  if(ingest_build_timestamp(timestamp, sizeof(timestamp)) != 0)
    return(-1);

  seq_number = ++g_state[source_index].seq_number;
  if(valid_str((char*)source_name) == 0)
    source_name = g_sources[source_index].name;
  if(ingest_build_output_name(fname, sizeof(fname), timestamp, seq_number,
			      source_name,
			      g_sources[source_index].output_suffix) != 0)
    return(-1);

  if(cursor_tag != NULL){
    strncpy(g_state[source_index].cursor, cursor_tag,
	    sizeof(g_state[source_index].cursor));
    g_state[source_index].cursor[sizeof(g_state[source_index].cursor) - 1] = '\0';
    (void)ingest_parse_signature(cursor_tag, &mtime, &size);
    g_state[source_index].cursor_mtime = mtime;
    g_state[source_index].cursor_size = size;
  }else{
    snprintf(g_state[source_index].cursor, sizeof(g_state[source_index].cursor),
	     "%llu:%llu", mtime, size);
  }

  g_state[source_index].last_polled = now;

  if(ingest_write_record(source_index, fname, output_path, seq_number) != 0)
    return(-1);

  if(valid_str(g.internet_ingest_statefile))
    (void)internet_ingest_state_save(g.internet_ingest_statefile);

  return(0);
}

int internet_ingest_format_handoff(char *buffer, size_t buffer_size,
	unsigned int seq_number, unsigned int product_type,
	unsigned int product_category, unsigned int product_code,
	int np_channel_index, const char *fname, const char *fpath){
  int n;

  if((buffer == NULL) || (buffer_size == 0) || (fname == NULL) ||
     (fpath == NULL))
    return(-1);

  n = snprintf(buffer, buffer_size, "%u %u %u %u %d %s %s\n",
	       seq_number, product_type, product_category, product_code,
	       np_channel_index, fname, fpath);
  if((n < 0) || ((size_t)n >= buffer_size))
    return(-1);

  return(n);
}

static void *ingest_thread_main(void *arg __attribute__((unused))){
  unsigned int sleep_secs;

  sleep_secs = (g.internet_ingest_poll_interval_secs > 0) ?
    (unsigned int)g.internet_ingest_poll_interval_secs : 1U;

  while((gr.quit_flag == 0) && (get_quit_flag() == 0)){
    (void)internet_ingest_poll_once();
    sleep(sleep_secs);
  }

  return(NULL);
}

static int ingest_poll_source(size_t index){
  char path[INTERNET_INGEST_PATH_MAX];
  char name[INTERNET_INGEST_NAME_MAX];
  char signature[128];
  unsigned char *payload = NULL;
  size_t payload_size = 0;
  int status = 0;

  if(ingest_find_latest_file(index, path, sizeof(path), name, sizeof(name),
			     signature, sizeof(signature)) != 0)
    return(0);

  if(strcmp(g_state[index].cursor, signature) == 0)
    return(0);

  status = ingest_read_file(path, &payload, &payload_size);
  if(status != 0)
    return(status);

  status = internet_ingest_emit_payload(index, name, (const char*)payload,
					payload_size, signature);
  free(payload);

  return(status);
}

static int ingest_source_input_path(size_t index, char *buffer,
	size_t buffer_size){
  char root[INTERNET_INGEST_PATH_MAX];
  const char *subdir;

  if((index >= internet_ingest_source_count()) || (buffer == NULL) ||
     (buffer_size == 0))
    return(-1);

  if(ingest_path_join(root, sizeof(root), g.internet_ingest_root,
		      INTERNET_INGEST_INBOX_DIR) != 0)
    return(-1);

  subdir = g_sources[index].input_subdir;
  if(valid_str((char*)subdir) == 0)
    subdir = g_sources[index].name;

  if(ingest_path_join(buffer, buffer_size, root, subdir) != 0)
    return(-1);

  return(0);
}

static int ingest_source_output_dir(size_t index, char *buffer,
	size_t buffer_size){
  char root[INTERNET_INGEST_PATH_MAX];

  if((index >= internet_ingest_source_count()) || (buffer == NULL) ||
     (buffer_size == 0))
    return(-1);

  if(ingest_path_join(root, sizeof(root), g.internet_ingest_root,
		      INTERNET_INGEST_OUTBOX_DIR) != 0)
    return(-1);

  if(ingest_path_join(buffer, buffer_size, root, g_sources[index].name) != 0)
    return(-1);

  return(0);
}

static int ingest_source_output_path(size_t index, const char *source_name,
	char *buffer, size_t buffer_size){
  char dir[INTERNET_INGEST_PATH_MAX];
  char timestamp[32];
  unsigned int seq_number;
  char fname[INTERNET_INGEST_NAME_MAX];

  if(ingest_source_output_dir(index, dir, sizeof(dir)) != 0)
    return(-1);

  if(make_dir_tree(dir, g.subdir_product_mode) != 0)
    return(-1);

  if(ingest_build_timestamp(timestamp, sizeof(timestamp)) != 0)
    return(-1);

  seq_number = g_state[index].seq_number + 1;
  if(valid_str((char*)source_name) == 0)
    source_name = g_sources[index].name;
  if(ingest_build_output_name(fname, sizeof(fname), timestamp, seq_number,
			      source_name,
			      g_sources[index].output_suffix) != 0)
    return(-1);

  if(ingest_path_join(buffer, buffer_size, dir, fname) != 0)
    return(-1);

  return(0);
}

static int ingest_file_signature(const char *path, const char *name,
	char *signature, size_t signature_size, unsigned long long *mtime,
	unsigned long long *size){
  struct stat st;

  if((path == NULL) || (signature == NULL) || (signature_size == 0))
    return(-1);

  if(stat(path, &st) != 0)
    return(-1);

  if(S_ISREG(st.st_mode) == 0)
    return(-1);

  if(mtime != NULL)
    *mtime = (unsigned long long)st.st_mtime;
  if(size != NULL)
    *size = (unsigned long long)st.st_size;

  if(name == NULL)
    name = "";

  if(snprintf(signature, signature_size, "%llu:%llu:%s",
	      (unsigned long long)st.st_mtime,
	      (unsigned long long)st.st_size,
	      name) >= (int)signature_size)
    return(-1);

  return(0);
}

static int ingest_scan_directory(const char *dir,
	struct ingest_candidate_st *best){
  DIR *dp;
  struct dirent *de;
  char candidate[INTERNET_INGEST_PATH_MAX];
  struct stat st;
  struct ingest_candidate_st nested;
  int status = 0;

  if((dir == NULL) || (best == NULL))
    return(-1);

  dp = opendir(dir);
  if(dp == NULL){
    if(errno == ENOENT)
      return(0);
    return(-1);
  }

  while((de = readdir(dp)) != NULL){
    if(de->d_name[0] == '.')
      continue;

    if(ingest_path_join(candidate, sizeof(candidate), dir, de->d_name) != 0)
      continue;

    if(stat(candidate, &st) != 0)
      continue;

    if(S_ISDIR(st.st_mode) != 0){
      memset(&nested, 0, sizeof(nested));
      status = ingest_scan_directory(candidate, &nested);
      if(status != 0)
	break;
      if(nested.have_best != 0){
	if((best->have_best == 0) ||
	   (nested.st.st_mtime > best->st.st_mtime) ||
	   ((nested.st.st_mtime == best->st.st_mtime) &&
	    (nested.st.st_size > best->st.st_size)) ||
	   ((nested.st.st_mtime == best->st.st_mtime) &&
	    (nested.st.st_size == best->st.st_size) &&
	    (strcmp(nested.name, best->name) > 0))){
	  *best = nested;
	}
      }
      continue;
    }

    if(S_ISREG(st.st_mode) == 0)
      continue;

    if((best->have_best == 0) ||
       (st.st_mtime > best->st.st_mtime) ||
       ((st.st_mtime == best->st.st_mtime) && (st.st_size > best->st.st_size)) ||
       ((st.st_mtime == best->st.st_mtime) && (st.st_size == best->st.st_size) &&
        (strcmp(de->d_name, best->name) > 0))){
      best->have_best = 1;
      best->st = st;
      strncpy(best->path, candidate, sizeof(best->path));
      best->path[sizeof(best->path) - 1] = '\0';
      strncpy(best->name, de->d_name, sizeof(best->name));
      best->name[sizeof(best->name) - 1] = '\0';
    }
  }

  closedir(dp);
  return(status);
}

static int ingest_find_latest_file(size_t index, char *path, size_t path_size,
	char *name, size_t name_size, char *signature, size_t signature_size){
  char dir[INTERNET_INGEST_PATH_MAX];
  struct ingest_candidate_st best;
  int status;

  if(ingest_source_input_path(index, dir, sizeof(dir)) != 0)
    return(-1);

  memset(&best, 0, sizeof(best));
  status = ingest_scan_directory(dir, &best);
  if(status != 0)
    return(status);
  if(best.have_best == 0)
    return(-1);

  if(ingest_file_signature(best.path, best.name, best.signature,
			   sizeof(best.signature), NULL, NULL) != 0)
    return(-1);

  if(path != NULL){
    strncpy(path, best.path, path_size);
    path[path_size - 1] = '\0';
  }
  if(name != NULL){
    strncpy(name, best.name, name_size);
    name[name_size - 1] = '\0';
  }
  if(signature != NULL){
    strncpy(signature, best.signature, signature_size);
    signature[signature_size - 1] = '\0';
  }

  return(0);
}

static int ingest_read_file(const char *path, unsigned char **payload,
	size_t *payload_size){
  FILE *fp;
  off_t fsize = 0;
  unsigned char *buf = NULL;
  size_t nread;

  if((path == NULL) || (payload == NULL) || (payload_size == NULL))
    return(-1);

  *payload = NULL;
  *payload_size = 0;

  if(get_file_size((char*)path, &fsize) != 0)
    return(-1);

  fp = fopen(path, "rb");
  if(fp == NULL)
    return(-1);

  buf = malloc((size_t)fsize + 1);
  if(buf == NULL){
    fclose(fp);
    return(-1);
  }

  nread = fread(buf, 1, (size_t)fsize, fp);
  fclose(fp);
  if(nread != (size_t)fsize){
    free(buf);
    return(-1);
  }

  *payload = buf;
  *payload_size = (size_t)fsize;
  return(0);
}

static int ingest_write_record(size_t source_index, const char *fname,
	const char *fpath, unsigned int seq_number){
  char record[INTERNET_INGEST_RECORD_MAX];
  unsigned char sizebuf[4];
  int record_len;
  int fd = -1;
  int status = 0;
  uint32_t wire_len;

  if((fname == NULL) || (fpath == NULL))
    return(-1);

  if(valid_str(g.internet_ingest_fifo) == 0)
    return(0);

#ifndef INTERNET_INGEST_NO_THREADS
  if(gr.f_reader_created == 0)
    return(0);
#endif

  record_len = internet_ingest_format_handoff(record, sizeof(record),
	  seq_number,
	  g_sources[source_index].product_type,
	  g_sources[source_index].product_category,
	  g_sources[source_index].product_code,
	  (int)source_index, fname, fpath);
  if(record_len < 1)
    return(-1);

  wire_len = (uint32_t)(record_len - 1);
  pack_uint32(sizebuf, wire_len, 0);

  fd = open(g.internet_ingest_fifo, O_WRONLY | O_NONBLOCK);
  if(fd == -1){
    if(errno == ENXIO)
      return(0);
    return(-1);
  }

  status = ingest_write_fd(fd, sizebuf, sizeof(sizebuf));
  if(status == 0)
    status = ingest_write_fd(fd, record, (size_t)record_len);

  close(fd);
  return(status);
}

static int ingest_write_fd(int fd, const void *buffer, size_t size){
  const unsigned char *p = (const unsigned char*)buffer;
  size_t left = size;
  ssize_t n;

  while(left > 0){
    n = write(fd, p, left);
    if(n < 0){
      if(errno == EINTR)
	continue;
      return(-1);
    }
    p += n;
    left -= (size_t)n;
  }

  return(0);
}

static void ingest_set_default_state(void){
  size_t i;

  for(i = 0; i < internet_ingest_source_count(); ++i){
    g_state[i].enabled = ingest_state_enabled_from_config(i);
    g_state[i].cursor_mtime = 0;
    g_state[i].cursor_size = 0;
    g_state[i].seq_number = 0;
    g_state[i].last_polled = 0;
    g_state[i].cursor[0] = '\0';
  }
}

static int ingest_state_enabled_from_config(size_t index){
  const struct internet_ingest_source_desc *desc;
  int is_tgftp;

  desc = internet_ingest_source_desc_at(index);
  if(desc == NULL)
    return(0);

  is_tgftp = (desc->default_url != NULL) &&
    (strncmp(desc->default_url, "https://tgftp.nws.noaa.gov/", 27) == 0);
  if(is_tgftp != 0){
    if(g.internet_ingest_tgftp_text_enable == 0)
      return(0);
    return(ingest_tgftp_family_enabled(desc->family));
  }

  if(strcmp(desc->name, "weather-gov-alerts") == 0)
    return(g.internet_ingest_weather_gov_alerts_enable);

  if(strcmp(desc->name, "metar-tgftp") == 0)
    return(g.internet_ingest_metar_tgftp_enable);
  if(strcmp(desc->name, "goes-s3") == 0)
    return(g.internet_ingest_goes_s3_enable);
  if(strcmp(desc->name, "goes-star-tiff") == 0)
    return(g.internet_ingest_goes_star_tiff_enable);
  if(strcmp(desc->name, "nexrad-l2-s3") == 0)
    return(g.internet_ingest_nexrad_l2_s3_enable);
  if(strcmp(desc->name, "nexrad-l3-s3") == 0)
    return(g.internet_ingest_nexrad_l3_s3_enable);
  if(strcmp(desc->name, "mrms-s3") == 0)
    return(g.internet_ingest_mrms_s3_enable);
  if(strcmp(desc->name, "uv-index-nomads") == 0)
    return(g.internet_ingest_uv_index_nomads_enable);
  if(strcmp(desc->name, "eemwin-ftp") == 0)
    return(g.internet_ingest_eemwin_ftp_enable);

  return(0);
}

static int ingest_runtime_prepare(void){
  if(valid_str(g.internet_ingest_root) == 0)
    return(-1);

  gr.root = g.internet_ingest_root;
  gr.state_path = g.internet_ingest_statefile;
  gr.fifo_path = g.internet_ingest_fifo;
  gr.quit_flag = 0;

  return(ingest_make_dirs());
}

static void ingest_runtime_destroy(void){
  gr.root = NULL;
  gr.state_path = NULL;
  gr.fifo_path = NULL;
}

static int ingest_make_dirs(void){
  char inbox[INTERNET_INGEST_PATH_MAX];
  char outbox[INTERNET_INGEST_PATH_MAX];
  int status = 0;

  if(make_dir_tree(gr.root, g.subdir_product_mode) != 0)
    return(-1);

  if(ingest_path_join(inbox, sizeof(inbox), gr.root,
		      INTERNET_INGEST_INBOX_DIR) != 0)
    return(-1);
  if(make_dir_tree(inbox, g.subdir_product_mode) != 0)
    return(-1);

  if(ingest_path_join(outbox, sizeof(outbox), gr.root,
		      INTERNET_INGEST_OUTBOX_DIR) != 0)
    return(-1);
  if(make_dir_tree(outbox, g.subdir_product_mode) != 0)
    return(-1);

  if(valid_str(gr.state_path))
    status = create_path_dirs(gr.state_path, g.subdir_product_mode);
  if(status == 0 && valid_str(gr.fifo_path))
    status = create_path_dirs(gr.fifo_path, g.subdir_product_mode);

  return(status);
}

#ifndef INTERNET_INGEST_NO_THREADS
static int ingest_start_reader(void){
  int status = 0;

  memset(&gr.reader, 0, sizeof(gr.reader));
  gr.reader.slavetype = SLAVETYPE_INFIFO;
  gr.reader.infifo = g.internet_ingest_fifo;
  gr.reader.options.infifo_mode = g.internet_ingest_fifo_mode;
  gr.reader.options.infifo_grp = g.group;
  gr.reader.options.slavestatsfile = g.slavestatsfile;
  gr.reader.options.slave_masterport = g.slave_masterport;
  gr.reader.options.slave_read_timeout_secs =
    (g.internet_ingest_poll_interval_secs > 0) ?
    g.internet_ingest_poll_interval_secs : 1;
  gr.reader.options.slave_read_timeout_retry = 0;
  gr.reader.options.slave_reopen_timeout_secs = 1;
  gr.reader.options.slave_so_rcvbuf = -1;
  gr.reader.options.slave_stats_logperiod_secs = g.slave_stats_logperiod_secs;

  status = slavein_spawn_thread(&gr.reader);
  if(status == 0)
    gr.f_reader_created = 1;

  return(status);
}

static void ingest_stop_reader(void){
  if(gr.f_reader_created == 1){
    slavein_kill_thread(&gr.reader);
    gr.f_reader_created = 0;
  }
}
#else
static int ingest_start_reader(void){ return(0); }
static void ingest_stop_reader(void){ }
#endif

static int ingest_start_thread(void){
  int status = 0;

  status = pthread_create(&gr.poll_thread_id, NULL, ingest_thread_main, NULL);
  if(status == 0)
    gr.f_poll_thread_created = 1;

  return(status);
}

static void ingest_stop_thread(void){
  if(gr.f_poll_thread_created == 1){
    gr.quit_flag = 1;
    (void)pthread_cancel(gr.poll_thread_id);
    (void)pthread_join(gr.poll_thread_id, NULL);
    gr.f_poll_thread_created = 0;
  }
}

static int ingest_build_timestamp(char *buffer, size_t buffer_size){
  time_t now;
  struct tm tm_now;

  if((buffer == NULL) || (buffer_size == 0))
    return(-1);

  now = time(NULL);
  if(gmtime_r(&now, &tm_now) == NULL)
    return(-1);

  if(strftime(buffer, buffer_size, "%Y%m%dT%H%M%SZ", &tm_now) == 0)
    return(-1);

  return(0);
}

static int ingest_build_output_name(char *buffer, size_t buffer_size,
	const char *timestamp, unsigned int seq_number,
	const char *source_name, const char *suffix){
  int n;
  const char *ext;

  if((buffer == NULL) || (buffer_size == 0) ||
     (timestamp == NULL) || (source_name == NULL))
    return(-1);

  n = snprintf(buffer, buffer_size, "%s-%06u-%s",
	       timestamp, seq_number, source_name);
  if((n < 0) || ((size_t)n >= buffer_size))
    return(-1);

  ext = strrchr(source_name, '.');
  if((ext == NULL) && valid_str((char*)suffix) != 0){
    if(snprintf(buffer + n, buffer_size - (size_t)n, ".%s", suffix) >=
       (int)(buffer_size - (size_t)n))
      return(-1);
  }

  ingest_sanitize_component(buffer);
  return(0);
}

static int ingest_parse_signature(const char *signature,
	unsigned long long *mtime, unsigned long long *size){
  unsigned long long sig_mtime = 0;
  unsigned long long sig_size = 0;

  if((signature == NULL) || (signature[0] == '\0'))
    return(-1);

  if(sscanf(signature, "%llu:%llu", &sig_mtime, &sig_size) != 2)
    return(-1);

  if(mtime != NULL)
    *mtime = sig_mtime;
  if(size != NULL)
    *size = sig_size;

  return(0);
}

static void ingest_sanitize_component(char *buffer){
  size_t i;

  if(buffer == NULL)
    return;

  for(i = 0; buffer[i] != '\0'; ++i){
    if((buffer[i] == '/') || (buffer[i] == ' ') || (buffer[i] == '\t'))
      buffer[i] = '_';
  }
}

static int ingest_path_join(char *buffer, size_t buffer_size, const char *a,
	const char *b){
  int n;

  if((buffer == NULL) || (buffer_size == 0) || (a == NULL) || (b == NULL))
    return(-1);

  n = snprintf(buffer, buffer_size, "%s/%s", a, b);
  if((n < 0) || ((size_t)n >= buffer_size))
    return(-1);

  return(0);
}

static int ingest_tgftp_family_enabled(const char *family){
  const char *p;
  const char *q;
  size_t family_len;

  if(valid_str((char*)family) == 0)
    return(0);
  if(valid_str(g.internet_ingest_tgftp_families) == 0)
    return(1);

  if(strstr(g.internet_ingest_tgftp_families, "all") != NULL)
    return(1);

  family_len = strlen(family);
  p = g.internet_ingest_tgftp_families;
  while(*p != '\0'){
    while((*p == ' ') || (*p == ',') || (*p == '\t'))
      ++p;
    q = p;
    while((*q != '\0') && (*q != ' ') && (*q != ',') && (*q != '\t'))
      ++q;
    if((size_t)(q - p) == family_len && strncmp(p, family, family_len) == 0)
      return(1);
    p = q;
  }

  return(0);
}
