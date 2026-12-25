// per-TB instruction counts per vcpu; written at exit: "<vcpu> <vaddr> <n_insns> <execs>"
#include <glib.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <signal.h>
#include <qemu-plugin.h>
QEMU_PLUGIN_EXPORT int qemu_plugin_version = QEMU_PLUGIN_VERSION;
#define MAXV 64
typedef struct { uint64_t pc; uint32_t n; struct qemu_plugin_scoreboard *sb; qemu_plugin_u64 c; } TB;
static GHashTable *h; static GMutex m; static const char *out="prof.txt";
static uint64_t mark; static int nm=0;
static void onmark(unsigned v,void*u);
static void trans(qemu_plugin_id_t id, struct qemu_plugin_tb *tb){
  uint64_t pc=qemu_plugin_tb_vaddr(tb); uint32_t n=qemu_plugin_tb_n_insns(tb);
  uint64_t k=pc*131+n; g_mutex_lock(&m); TB*t=g_hash_table_lookup(h,(gpointer)k);
  if(!t){t=g_new0(TB,1);t->pc=pc;t->n=n;t->sb=qemu_plugin_scoreboard_new(8);t->c=qemu_plugin_scoreboard_u64(t->sb);g_hash_table_insert(h,(gpointer)k,t);}
  g_mutex_unlock(&m);
  if(mark&&pc==mark) qemu_plugin_register_vcpu_tb_exec_cb(tb,onmark,QEMU_PLUGIN_CB_NO_REGS,NULL);
  qemu_plugin_register_vcpu_tb_exec_inline_per_vcpu(tb,QEMU_PLUGIN_INLINE_ADD_U64,t->c,1);
}
static int every=0;
static void wr(const char*fn){
  FILE*f=fopen(fn,"w"); g_mutex_lock(&m); GHashTableIter it; gpointer k,v; g_hash_table_iter_init(&it,h); int nv=qemu_plugin_num_vcpus();
  while(g_hash_table_iter_next(&it,&k,&v)){TB*t=v; for(int i=0;i<nv;i++){uint64_t c=qemu_plugin_u64_get(t->c,i); if(c) fprintf(f,"%d %lx %u %lu\n",i,(unsigned long)t->pc,t->n,(unsigned long)c);}}
  g_mutex_unlock(&m); fclose(f);
}
static void onmark(unsigned v,void*u){char*fn=g_strdup_printf("%s.m%d",out,nm++);wr(fn);g_free(fn);}
static void dump(qemu_plugin_id_t id,void*p){wr(out);}
static gpointer th(gpointer x){for(int i=1;;i++){g_usleep(every*1000000L);char*fn=g_strdup_printf("%s.%03d",out,i);wr(fn);g_free(fn);}}
QEMU_PLUGIN_EXPORT int qemu_plugin_install(qemu_plugin_id_t id,const qemu_info_t*info,int argc,char**argv){
  for(int i=0;i<argc;i++) if(!strncmp(argv[i],"out=",4)) out=g_strdup(argv[i]+4); else if(!strncmp(argv[i],"every=",6)) every=atoi(argv[i]+6); else if(!strncmp(argv[i],"mark=",5)) mark=strtoull(argv[i]+5,0,16)&~1ULL;
  if(every) g_thread_new("d",th,NULL);
  h=g_hash_table_new(NULL,NULL); qemu_plugin_register_vcpu_tb_trans_cb(id,trans); qemu_plugin_register_atexit_cb(id,dump,NULL); return 0;}
