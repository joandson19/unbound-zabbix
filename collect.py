#!/usr/bin/python3
import json, subprocess, sys, re, time, os, shutil

CONFIG='/etc/unbound-zabbix.json'

def config():
    if not os.path.exists(CONFIG): return {}
    with open(CONFIG) as f: return json.load(f)

CFG=config()
CONTROL=CFG.get('control_command',['unbound-control'])

def run(args):
    return subprocess.check_output(args, text=True, timeout=2, stderr=subprocess.DEVNULL)

def stats():
    data={}
    for line in run(CONTROL+['stats_noreset']).splitlines():
        k, sep, v=line.partition('=')
        if not sep: continue
        try: data[k]=int(v) if re.fullmatch(r'-?\d+',v) else float(v)
        except ValueError: continue
    for k in ('total.num.queries','total.num.cachehits','total.num.cachemiss','time.up'):
        if k not in data: raise ValueError('missing '+k)
    data.setdefault('num.rpz.action.rpz-nxdomain',0)
    for k in ('num.query.ipv6','num.query.tcp'): data.setdefault(k,0)
    return data

def rpz():
    p=CFG.get('rpz_file','/etc/unbound/rpz/rpz.zone')
    with open(p) as f: text=f.read()
    serial=re.search(r'\bSOA\s+\S+\s+\S+\s*\(\s*(\d+)',text,re.I)
    if not serial: raise ValueError('SOA missing')
    loaded=re.search(r'^'+re.escape(CFG.get('rpz_zone','rpz.'))+r'\s+serial\s+(\d+)',run(CONTROL+['list_auth_zones']),re.M)
    if not loaded: raise ValueError('RPZ not loaded')
    return {'count':sum(bool(re.match(r'^\S+\s+CNAME\s+\.\s*(?:;.*)?$',l,re.I)) for l in text.splitlines()),'age':max(0,int(time.time()-os.stat(p).st_mtime)),'serial':int(serial[1]),'loaded':int(loaded[1]),'match':int(serial[1]==loaded[1])}

def dns(server,domain,expected,ad=False):
    try:
        s=run(['dig','@'+server,domain,'A','+dnssec','+time=1','+tries=1','+noall','+comments'])
        return int(('status: '+expected+',') in s and (not ad or bool(re.search(r'flags:[^;]*\bad\b',s))))
    except (subprocess.SubprocessError,OSError): return 0

def ntp():
    s=run(['ntpq','-c','rv']); m=re.search(r'\bstratum=(\d+)',s); l=re.search(r'\bleap=(\d+)',s)
    if not m or not l: raise ValueError('ntpq incomplete')
    return {'stratum':int(m[1]),'valid':int(1<=int(m[1])<=15 and l[1]!='11')}

if __name__=='__main__':
    try:
        mode=sys.argv[1]
        if mode=='stats': result=stats()
        elif mode=='firewall':
            if not shutil.which('systemctl') or not os.path.isdir('/run/systemd/system'): raise ValueError('firewall check unavailable outside systemd')
            result=int(subprocess.run(['systemctl','is-active','--quiet','nftables'],timeout=2).returncode==0)
        elif mode=='rpz': result=rpz()
        elif mode=='ntp': result=ntp()
        elif mode=='dns4': result=dns(CFG.get('dns4','127.0.0.1'),'cloudflare.com','NOERROR',True)
        elif mode=='dns6': result=dns(CFG.get('dns6','::1'),'cloudflare.com','NOERROR',True)
        elif mode=='bogus': result=dns('127.0.0.1','dnssec-failed.org','SERVFAIL')
        else: raise ValueError('unknown mode')
        print(json.dumps(result,allow_nan=False,separators=(',',':')))
    except Exception as e:
        print('ZBX_NOTSUPPORTED: '+str(e)); sys.exit(1)
