# Walkability check without a game client: run from the UEFN editor's Python.
# Samples every standable surface on a 64 cm grid with line traces, links neighbours a player can step between
# (three parallel traces at three heights, so narrow gaps do not count), and finds the cheapest walk.
#   route(box, start, target) -> (nodes reached, drops used, thinned waypoints with z relative to 21987)
# box = (x0, x1, y0, y1); up = highest step (stairs rise ~49 per cell); drop = deepest one-way drop allowed.
import unreal
from collections import deque

_W = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
_Q = unreal.TraceTypeQuery.TRACE_TYPE_QUERY1
CELL = 64.0
STEP = 62.0        # walk up without jumping
JUMP = 62.0        # set higher to allow jumping up ledges
DROP = 62.0        # set higher to allow one-way drops
IGN = []          # actors the walk traces pass through (doors)


def _hit(a, b):
    h = unreal.SystemLibrary.line_trace_single(_W, unreal.Vector(*a), unreal.Vector(*b), _Q, True, IGN,
                                               unreal.DrawDebugTrace.NONE, True)
    return h.to_tuple()[4] if h else None


def surfaces(x, y, zlo, zhi):
    # Every surface in this column with standing headroom. A trace that starts inside a solid piece reports a
    # hit at its own start, so those are skipped and the next trace starts well below.
    out = []
    z = zhi
    for _ in range(60):
        p = _hit((x, y, z), (x, y, zlo))
        if p is None:
            break
        if z - p.z > 2.0 and _hit((x, y, p.z + 12), (x, y, p.z + 185)) is None:
            out.append(p.z)
        z = p.z - 45.0
        if z <= zlo:
            break
    return out


import heapq
def route(box, start, target, up=75.0, drop=75.0, zlo=21000.0, zhi=28500.0):
  # Cheapest walk from start to the reached node nearest target; drops cost extra so stairs are preferred.
  X0,X1,Y0,Y1=box
  nx, ny = int((X1 - X0) / CELL), int((Y1 - Y0) / CELL)
  surf={}
  for i in range(nx):
    for j in range(ny):
      s=surfaces(X0+i*CELL, Y0+j*CELL, zlo, zhi)
      if s: surf[(i,j)]=s
  si,sj=int(round((start[0]-X0)/CELL)),int(round((start[1]-Y0)/CELL))
  first=(si,sj,min(surf[(si,sj)],key=lambda z:abs(z-start[2])))
  dist={first:0.0}; par={first:None}; pq=[(0.0,first)]
  while pq:
    d,k=heapq.heappop(pq)
    if d>dist[k]: continue
    i,j,z=k; ax,ay=X0+i*CELL,Y0+j*CELL
    for di,dj in ((1,0),(-1,0),(0,1),(0,-1)):
      for zb in surf.get((i+di,j+dj),()):
        if zb-z>up or z-zb>drop: continue
        top=max(z,zb)
        blocked=False
        for off in (-34.0,0.0,34.0):
          ox,oy=off*abs(dj),off*abs(di)
          for h in (55.0,110.0,170.0):
            if _hit((ax+ox,ay+oy,top+h),(ax+ox+di*CELL,ay+oy+dj*CELL,top+h)): blocked=True; break
          if blocked: break
        if blocked: continue
        nd=d+1.0+(60.0 if z-zb>up else 0.0)+abs(zb-z)/40.0
        kk=(i+di,j+dj,zb)
        if nd<dist.get(kk,1e18): dist[kk]=nd; par[kk]=k; heapq.heappush(pq,(nd,kk))
  best=min(dist,key=lambda k:(X0+k[0]*CELL-target[0])**2+(Y0+k[1]*CELL-target[1])**2+(k[2]-target[2])**2)
  pts=[]; k=best
  while k is not None:
    pts.append((int(X0+k[0]*CELL),int(Y0+k[1]*CELL),int(k[2]-21987))); k=par[k]
  pts.reverse()
  drops=[(a,b) for a,b in zip(pts,pts[1:]) if a[2]-b[2]>up]
  thin=[pts[0]]
  for a,b,c in zip(pts,pts[1:],pts[2:]):
    turn=(b[0]-a[0],b[1]-a[1])!=(c[0]-b[0],c[1]-b[1])
    far=abs(b[0]-thin[-1][0])+abs(b[1]-thin[-1][1])
    if (turn and far>=350) or far>=1000 or a[2]-b[2]>up or b[2]-c[2]>up: thin.append(b)
  thin.append(pts[-1])
  return len(dist),drops,thin
