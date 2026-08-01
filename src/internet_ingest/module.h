/*
 * Copyright (c) 2026 Chris Zenzel <christopher@cdz.one>
 *
 * Site: https://cdz.one
 *
 * Modified: 2026-07-31
 */
#ifndef INTERNET_INGEST_MODULE_H
#define INTERNET_INGEST_MODULE_H

#include <stddef.h>
#include <time.h>

struct internet_ingest_source_desc {
  const char *name;
  const char *family;
  const char *input_subdir;
  const char *default_url;
  const char *output_suffix;
  unsigned int product_type;
  unsigned int product_category;
  unsigned int product_code;
  int default_enabled;
  int default_poll_interval_secs;
  int default_offset_secs;
};

struct internet_ingest_source_state {
  int enabled;
  unsigned long long cursor_mtime;
  unsigned long long cursor_size;
  unsigned int seq_number;
  time_t last_polled;
  char cursor[128];
};

int internet_ingest_init(void);
void internet_ingest_cleanup(void);
int internet_ingest_spawn(void);
void internet_ingest_kill(void);

size_t internet_ingest_source_count(void);
const struct internet_ingest_source_desc *internet_ingest_source_desc_at(
	size_t index);
const struct internet_ingest_source_state *internet_ingest_source_state_at(
	size_t index);

int internet_ingest_poll_once(void);
int internet_ingest_state_save(const char *path);
int internet_ingest_state_load(const char *path);

int internet_ingest_emit_payload(size_t source_index, const char *source_name,
	const char *payload, size_t payload_size, const char *cursor_tag);
int internet_ingest_format_handoff(char *buffer, size_t buffer_size,
	unsigned int seq_number, unsigned int product_type,
	unsigned int product_category, unsigned int product_code,
	int np_channel_index, const char *fname, const char *fpath);

#endif
