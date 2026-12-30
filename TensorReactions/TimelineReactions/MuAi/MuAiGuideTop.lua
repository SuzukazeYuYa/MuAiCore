local tbl = 
{
	
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "331c4e3d-f6bd-9590-bdd9-eb8fecedb7a2",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideP1={loop={orders={}},panto={orders={}}}\nself.used=true\n",
							name = "动态指路",
							uuid = "3b2ff97f-5991-8771-a097-7a6e334ce5b4",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 3.4,
				name = "P1 编号和首轮火喷 - 初始化",
				timeRange = true,
				timelineIndex = 1,
				timerEndOffset = 2,
				timerStartOffset = -1,
				uuid = "b4786182-cf5b-a2ae-a0ac-1219efed4e6c",
				version = 2.1,
			},
		},
	}, 
	[3] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_1d3d535e_bdd2bbc8\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_1d3d535e_bdd2bbc8 = trState\nend\ntrState.lastTimer = trTime\n-- Role IDs are sufficient; unavailable job metadata must not block the map.\ntrState.waitStarted = trState.waitStarted or Now()\nlocal party = MuAiGuide.Party\nlocal slots = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal roles = {}\nlocal ready = type(party) == \"table\"\nif ready then\n    for index, slot in ipairs(slots) do\n        local member = party[slot]\n        local id = member and member.id\n        if type(id) ~= \"number\" or id <= 0 or roles[id] ~= nil then\n            ready = false\n            break\n        end\n        roles[id] = index\n    end\nend\nlocal player = MuAiGuide.GetPlayer()\nif not ready or player == nil or roles[player.id] == nil then\n    if TimeSince(trState.waitStarted) >= 3000 then\n        d(\"[MuAI TOP] 开场职责暂不可用, 后续机制将重新读取\")\n        data.MuAiGuideTopQueue_1d3d535e_bdd2bbc8 = nil; self.used = true\n    end\n    return\nend\ndata.muai_top = data.muai_top or {}\ndata.muai_top.roleByEntityID = roles\ndata.TopJobOrder = {}\nfor index, slot in ipairs(slots) do\n    local job = party[slot].job\n    if type(job) == \"number\" then data.TopJobOrder[job] = index end\nend\ndata.player = player\ndata.selfJobPos = roles[player.id]\ndata.DrawAllPos = false\ndata.MuAiGuideTopQueue_1d3d535e_bdd2bbc8 = nil; self.used = true\n",
							gVar = "ACR_RikuMNK2_CD",
							uuid = "bdd2bbc8-bd74-06ee-825b-d7a7a91e5f14",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				mechanicTime = 15,
				name = "初始化",
				timelineIndex = 3,
				timerOffset = -3,
				uuid = "1d3d535e-cd2c-9650-a3b0-33b0169dd71a",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "86fb500e-c452-2628-97dc-575ba3f33c90",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local top_frame_owner=\"047bac50-9be5-555f-9b2b-c06a9590b013\"\nlocal top_frame_name=\"P1 循环程序 - 踩塔接线\"\nlocal top_frame_stage=14\nlocal top_frame_end=62\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<14 or timer>62 then return end\nlocal state=data.topLoopGuide\nif not state or timer<state.timer-0.25 then\n    state={timer=timer}\n    data.topLoopGuide=state\nend\nlocal loopHits={29.1,38.1,47.1,56.1}\nlocal loopBoundaries={28.9,37.9,46.9,56.22}\nlocal guideWave=1\nwhile guideWave<=4 and timer>=loopBoundaries[guideWave] do guideWave=guideWave+1 end\nif state.finished then return end\nif guideWave>4 then state.finished=true return end\nlocal previewNext=guideWave>1 and timer<loopHits[guideWave-1]\nlocal changedCode=state.edgeGuideVersion~=6\nlocal frameTowers,frameTethers\nlocal function tetherKey(tethers)\n    local keys={}\n    for source,lines in pairs(tethers) do\n        for _,line in pairs(lines) do\n            if line.type==89 then keys[#keys+1]=tostring(source)..\":\"..tostring(line.targetid) end\n        end\n    end\n    table.sort(keys)\n    return table.concat(keys,\",\")\nend\n-- A new pair or a round handoff bypasses the ordinary 150ms tracking throttle.\n-- Only this small filtered snapshot runs on intervening frames while a pair is due.\nif not changedCode and state.wave==guideWave and state.previewNext==previewNext and state.guidePulse and TimeSince(state.guidePulse)<150 then\n    local due=math.min(4,guideWave+(timer>=loopHits[guideWave]-3.5 and 1 or 0))\n    local changed=false\n    if not state.towerPairs or #state.towerPairs<due then\n        frameTowers=TensorCore.entityList(\"contentid=2013245\") or {}\n        local fresh=0\n        for _,entity in pairs(frameTowers) do\n            if entity.pos and not (state.seenTowers and state.seenTowers[entity.id]) then fresh=fresh+1 end\n        end\n        changed=fresh==2\n    end\n    if not changed and (state.guideWait==\"当前两条线持有者未齐\" or state.guideWait==\"先站定交线\") then\n        frameTethers=Argus.getCurrentTethers() or {}\n        changed=tetherKey(frameTethers)~=state.guideTethers\n    end\n    if state.guideWait==\"Boss目标圈暂不可用\" then changed=true end\n    if not changed then return end\nend\nframeTethers=frameTethers or Argus.getCurrentTethers() or {}\nstate.guideTethers=tetherKey(frameTethers)\nstate.previewNext=previewNext\nstate.edgeGuideVersion=6\nstate.idleCheckBurst=not previewNext and loopHits[guideWave]>timer and loopHits[guideWave]-timer<=1\nstate.timer=timer\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    state.guideStarted=state.guideStarted or Now()\n    state.guideStartTimer=state.guideStartTimer or TensorReactions_CurrentTimer\n    state.guideName=name\n    state.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-state.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if state.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..state.guideWait) end\n        state.finished=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    state.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if state.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(state.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    state.guideWait=reason\nend\nlocal function top_orders(party, cache)\n    local out, pairsByNumber = {}, {{},{},{},{}}\n    for i,e in ipairs(party) do\n        local found=cache and cache[e.id]\n        if not found then\n            for n,b in ipairs(numberBuffs) do\n                if TensorCore.hasBuff(e,b) then\n                    if found then return nil end\n                    found=n\n                end\n            end\n        end\n        if not pairsByNumber[found] then return nil end\n        out[i]={order=found}\n        table.insert(pairsByNumber[found],i)\n    end\n    for _,pair in ipairs(pairsByNumber) do\n        if #pair~=2 then return nil end\n        out[pair[1]].group,out[pair[2]].group=1,2\n    end\n    return out\nend\nlocal function top_p1Snapshot(stage)\n    if state.orders then return true end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return false end\n    local input=data.topGuideP1 and data.topGuideP1[stage]\n    local orders=top_orders(party,input and input.orders)\n    if not orders then top_wait(\"八人麻将编号未齐\") return false end\n    local byID,slots={},{}\n    for i,e in ipairs(party) do byID[e.id],slots[e.id]=orders[i].order,i end\n    if input then input.orders=byID end\n    state.orders,state.mine,state.slots=orders,mine,slots\n    return true\nend\nlocal function top_angle(p, c)\n    c = c or {x=100,z=100}\n    return math.atan2(p.x-c.x,c.z-p.z) % (2*pi)\nend\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(state.guideStartTimer or timer)+state.guideLifetime/1000)\n    if state.guideUntil then finish=math.min(finish,state.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if state.guideShapes then\n        for _,uuid in ipairs(state.guideShapes) do Argus.deleteTimedShape(uuid) end\n        state.guideShapes=nil\n    end\n    local changed=state.guideKey~=key or not state.guidePoint or top_dist(p,state.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=state.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",state.guideName,key,p.x,p.z)) end\n    state.guideKey,state.guidePoint=key,top_copy(p)\n    state.guideDrawAt,state.guideDrawLife=Now(),life\n    state.guideWait=nil\n    return true\nend\nlocal function top_loopEdge(preferred)\n    local boss\n    -- Minion contentid is not the public BossMod OID. Use the live line endpoint first.\n    for _,lines in pairs(frameTethers) do\n        for _,line in pairs(lines) do\n            if line.type==89 and line.targetid then\n                local candidate=TensorCore.mGetEntity(line.targetid)\n                if candidate and candidate.pos and type(candidate.hitradius)==\"number\" and candidate.hitradius>0 then\n                    boss=candidate;state.idleBossID=candidate.id;break\n                end\n            end\n        end\n        if boss then break end\n    end\n    boss=boss or (state.idleBossID and TensorCore.mGetEntity(state.idleBossID))\n    if not boss or not boss.pos then\n        for _,entity in pairs(TensorCore.entityList(\"contentid=7695\") or {}) do\n            if entity.pos and type(entity.hitradius)==\"number\" and entity.hitradius>1 and\n               (not boss or entity.hitradius>boss.hitradius) then boss=entity end\n        end\n        if boss then state.idleBossID=boss.id end\n    end\n    if not boss or not boss.pos or type(boss.hitradius)~=\"number\" or boss.hitradius<=0 then\n        top_wait(\"Boss目标圈暂不可用\") return\n    end\n    state.idleCenter,state.idleRadius=top_copy(boss.pos),boss.hitradius+0.4\n    local angle=top_angle(preferred,boss.pos)\n    local goal,best\n    for i=-6,6 do\n        local point=top_point(angle+i*pi/90,state.idleRadius,boss.pos)\n        local safe=true\n        for _,tower in ipairs(state.towers) do if top_dist(point,tower)<3.35^2 then safe=false;break end end\n        if safe then\n            local score=top_dist(point,preferred)\n            if not best or score<best then goal,best=point,score end\n        end\n    end\n    if not goal then top_wait(\"目标圈边待机点暂被塔占据\") end\n    return goal\nend\nlocal function top_loopIdle(ps,wave,me)\n    local first,second=state.towers[1],state.towers[2]\n    local qa=math.floor((top_angle(first)+pi/4)/(pi/2))%4\n    local qb=math.floor((top_angle(second)+pi/4)/(pi/2))%4\n    if (qa-qb)%4~=2 then\n        -- The actual tower offsets rotate this bisector away from the diagonal waymark.\n        local a,b=top_angle(first),top_angle(second)\n        return top_loopEdge(top_point(math.atan2(sin(a)+sin(b),cos(a)+cos(b)),17)),\"双塔之间圈边\"\n    end\n    local nextTether=({3,4,1,2})[wave+1]\n    local nextTowers=state.towerPairs[wave+1]\n    local anchor,reason\n    if ps.order==nextTether then\n        -- Next round takes this round's same-priority line, not next round's drop spot.\n        anchor,reason=state.drops[ps.group],\"下一轮接线旁塔\"\n    elseif ps.order==wave+1 and nextTowers then\n        anchor,reason=nextTowers[ps.group],\"下一轮踩塔侧\"\n    elseif ps.order==wave+1 then\n        anchor,reason=state.towers[ps.group],\"本优先级预站塔侧\"\n    else\n        anchor,reason=me.pos,\"就近塔侧\"\n    end\n    if not state.idleTower or state.idleReason~=reason then\n        local d1,d2=top_dist(first,anchor),top_dist(second,anchor)\n        if ps.order==wave+1 then\n            local forbidden=ps.group==1 and 3 or 0\n            if qa==forbidden then d1=math.huge end\n            if qb==forbidden then d2=math.huge end\n        end\n        state.idleTower=(abs(d1-d2)<0.01 and ps.group) or (d1<d2 and 1 or 2)\n        state.idleReason=reason\n    end\n    local q=state.idleTower==1 and qa or qb\n    -- The cardinal selects a side; the final destination follows the actual boss ring.\n    return top_loopEdge(top_point(q*pi/2,14)),reason\nend\nlocal function top_loopOuter(goal,me)\n    if not goal then return end\n    -- This is a destination cue, not a walking waypoint. Opposite towers always\n    -- point to the selected tower side; never point into the empty tether cardinals.\n    for _,tower in ipairs(state.towers) do\n        if top_dist(goal,tower)<3.35^2 then top_wait(\"待机点暂被塔占据\") return end\n    end\n    for _,drop in ipairs(state.drops) do\n        if top_dist(goal,drop)<15.35^2 then top_wait(\"待机点暂在本轮放线范围内\") return end\n    end\n    if not state.previewNext then\n        for source,lines in pairs(frameTethers) do\n            for _,line in pairs(lines) do\n                if line.type==89 and state.slots[source] then\n                    if source==me.id then top_wait(\"先站定交线\") return end\n                    if state.idleCheckBurst then\n                        local holder=TensorCore.mGetEntity(source)\n                        if holder and holder.pos and top_dist(goal,holder.pos)<15.35^2 then\n                            top_wait(\"待机点暂在持线爆炸范围内\") return\n                        end\n                    end\n                end\n            end\n        end\n    end\n    return goal\nend\n\nlocal function top_programLoop()\n    if not top_begin(\"P1 循环程序\",46500) then return end\n    if not top_p1Snapshot(\"loop\") then return end\n    local mine=state.mine\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"循环程序时间轴未运行\") return end\n    local hits,wave=loopHits,guideWave\n    state.seenTowers=state.seenTowers or {}\n    state.towerPairs=state.towerPairs or {}\n    local nextPair=math.min(4,wave+(timer>=hits[wave]-3.5 and 1 or 0))\n    if #state.towerPairs<nextPair then\n        local fresh={}\n        for _,e in pairs(frameTowers or TensorCore.entityList(\"contentid=2013245\") or {}) do\n            if e.pos and not state.seenTowers[e.id] then fresh[#fresh+1]=e end\n        end\n        if #fresh==2 then\n            -- Both offsets beside A belong to the north cardinal. High priority goes N/E/S/W.\n            table.sort(fresh,function(a,b)\n                local qa=math.floor((top_angle(a.pos)+pi/4)/(pi/2))%4\n                local qb=math.floor((top_angle(b.pos)+pi/4)/(pi/2))%4\n                return qa<qb\n            end)\n            state.towerPairs[#state.towerPairs+1]={top_copy(fresh[1].pos),top_copy(fresh[2].pos)}\n            for _,e in ipairs(fresh) do state.seenTowers[e.id]=true end\n        end\n    end\n    if state.wave~=wave then\n        state.wave=wave\n        state.towers=state.towerPairs[wave]\n        state.drops=nil\n        state.idleTower,state.idleReason,state.idleVia=nil,nil,nil\n    end\n    state.towers=state.towerPairs[wave]\n    if state.towers and not state.drops then\n        local occupied={}\n        for _,p in ipairs(state.towers) do occupied[math.floor((top_angle(p)+pi/4)/(pi/2))%4]=true end\n        state.drops={}\n        for q=0,3 do if not occupied[q] then state.drops[#state.drops+1]=top_point(q*pi/2,18) end end\n    end\n    if not state.towers or not state.drops or #state.drops~=2 then top_wait(\"当前轮塔坐标未就绪\") return end\n    local ps=state.orders[mine]\n    local life=math.max(1,math.floor((loopBoundaries[wave]-timer)*1000))\n    state.guideUntil=loopBoundaries[wave]\n    if state.fixedWave==wave then\n        local guide=data.topMuAiFrameGuide\n        if not guide or guide.owner~=top_frame_owner then\n            top_emit(\"第\"..wave..\"轮踩塔\",state.towers[ps.group],life)\n        end\n        return\n    end\n    if ps.order==state.wave then\n        if top_emit(\"第\"..wave..\"轮踩塔\",state.towers[ps.group],life) then state.fixedWave=wave end\n    elseif ps.order==({3,4,1,2})[state.wave] then\n        local holders,carrying,actual,assigned={},false,{},{}\n        for source,lines in pairs(frameTethers) do\n            local slot=state.slots[source]\n            if slot then\n                for _,line in pairs(lines) do\n                    if line.type==89 then\n                        actual[#actual+1]=source\n                        if slot==mine then carrying=true end\n                        break\n                    end\n                end\n            end\n        end\n        table.sort(actual,function(a,b) return state.slots[a]<state.slots[b] end)\n        -- A correct recipient who already has a line keeps it, regardless of its origin.\n        -- Initial random holders can belong to the same priority; assign the remaining\n        -- line to the unfilled recipient instead of waiting for an impossible group pair.\n        for _,source in ipairs(actual) do\n            local order=state.orders[state.slots[source]]\n            if order.order==ps.order then holders[order.group],assigned[source]=source,true end\n        end\n        for _,source in ipairs(actual) do\n            local group=state.orders[state.slots[source]].group\n            if not assigned[source] and not holders[group] then holders[group],assigned[source]=source,true end\n        end\n        for _,source in ipairs(actual) do\n            if not assigned[source] then\n                for group=1,2 do if not holders[group] then holders[group],assigned[source]=source,true;break end end\n            end\n        end\n        if carrying then\n            top_emit(\"第\"..wave..\"轮拉线\",state.drops[ps.group],life)\n        else\n            if not holders[1] or not holders[2] then top_wait(\"当前两条线持有者未齐\") return end\n            local holder=TensorCore.mGetEntity(holders[ps.group])\n            if holder and holder.pos then top_emit(\"第\"..wave..\"轮接线\",holder.pos,math.min(1100,life)) end\n        end\n    else\n        local me=MuAiGuide.GetPlayer()\n        if not me or not me.pos then top_wait(\"本人坐标暂不可用\") return end\n        local goal,reason=top_loopIdle(ps,wave,me)\n        local point,route=top_loopOuter(goal,me)\n        if state.previewNext then state.guideUntil=loopHits[wave-1] end\n        if point then top_emit(\"第\"..wave..\"轮待机 - \"..reason..(route and \" - \"..route or \"\"),point,math.min(1100,life,state.previewNext and math.max(1,math.floor((loopHits[wave-1]-timer)*1000)) or life)) end\n    end\nend\ntop_programLoop()\n",
				executeType = 2,
				mechanicTime = 15,
				name = "P1 循环程序 - 踩塔接线",
				timeRange = true,
				timelineIndex = 3,
				timerEndOffset = 47,
				timerStartOffset = -1,
				uuid = "047bac50-9be5-555f-9b2b-c06a9590b013",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_161d4c60_272b1735\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_161d4c60_272b1735 = trState\nend\ntrState.lastTimer = trTime\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    trState.guideStarted=trState.guideStarted or Now()\n    trState.guideStartTimer=trState.guideStartTimer or TensorReactions_CurrentTimer\n    trState.guideName=name\n    trState.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-trState.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if trState.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..trState.guideWait) end\n        data.MuAiGuideTopQueue_161d4c60_272b1735 = nil; self.used = true\n        return false\n    end\n    if trState.guidePulse and TimeSince(trState.guidePulse)<150 then return false end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    trState.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if trState.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(trState.guideName)..\" 等待: \"..reason) end\n    trState.guideWait=reason\nend\nlocal function top_orders(party, cache)\n    local out, pairsByNumber = {}, {{},{},{},{}}\n    for i,e in ipairs(party) do\n        local found=cache and cache[e.id]\n        if not found then\n            for n,b in ipairs(numberBuffs) do\n                if TensorCore.hasBuff(e,b) then\n                    if found then return nil end\n                    found=n\n                end\n            end\n        end\n        if not pairsByNumber[found] then return nil end\n        out[i]={order=found}\n        table.insert(pairsByNumber[found],i)\n    end\n    for _,pair in ipairs(pairsByNumber) do\n        if #pair~=2 then return nil end\n        out[pair[1]].group,out[pair[2]].group=1,2\n    end\n    return out\nend\nlocal function top_p1Snapshot(stage)\n    if trState.orders then return true end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return false end\n    local input=data.topGuideP1 and data.topGuideP1[stage]\n    local orders=top_orders(party,input and input.orders)\n    if not orders then top_wait(\"八人麻将编号未齐\") return false end\n    local byID,slots={},{}\n    for i,e in ipairs(party) do byID[e.id],slots[e.id]=orders[i].order,i end\n    if input then input.orders=byID end\n    trState.orders,trState.mine,trState.slots=orders,mine,slots\n    return true\nend\nlocal function top_loopNumbers()\n    if not top_begin(\"P1 循环程序编号快照\",13000) then return end\n    if top_p1Snapshot(\"loop\") then data.MuAiGuideTopQueue_161d4c60_272b1735 = nil; self.used = true end\nend\ntop_loopNumbers()\n",
							name = "动态指路",
							uuid = "272b1735-d0f8-8a76-bb5d-af0a04a48e4f",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 15,
				name = "P1 循环与全能 - 编号接收",
				timeRange = true,
				timelineIndex = 3,
				timerEndOffset = 12,
				timerStartOffset = -1,
				uuid = "161d4c60-d555-725c-865f-9018c8d48c60",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 13,
				execute = "local timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" then return end\nif data.topMuAiFrameTimer and timer<data.topMuAiFrameTimer-0.25 then\n    for key,guide in pairs(data.topMuAiFrameGuides or {}) do\n        if not guide.issued or guide.issued>timer+0.25 then data.topMuAiFrameGuides[key]=nil end\n    end\n    if data.topGuideP2Sequence and data.topGuideP2Sequence.timer>timer+0.25 then data.topGuideP2Sequence=nil end\n    data.topMuAiFrameStage=nil\n    data.topMuAiFrameLastOwner=nil\nend\ndata.topMuAiFrameTimer=timer\ndata.topMuAiFrameGuide=nil\nlocal guides=data.topMuAiFrameGuides\nif not guides then return end\nlocal aoes\nlocal function signal(name)\n    if not name then return true end\n    local p2=data.topGuideP2Sequence\n    if name==\"p2combo\" then\n        local at=p2 and p2.comboAt\n        if not at or TimeSince(at)<150 then return false end\n        aoes=aoes or Argus.getCurrentAOEs() or {}\n        for _,a in pairs(aoes) do\n            if (a.aoeID==31525 or a.aoeID==31526 or a.aoeID==31531 or a.aoeID==31532 or a.aoeID==31533)\n                and a.startTime and a.duration and TimeSince(a.startTime)<a.duration*1000+100 then return false end\n        end\n        return true\n    elseif name==\"p2laser\" then\n        return p2 and p2.laserAt and TimeSince(p2.laserAt)>=150 or false\n    elseif name==\"p2knockback\" then\n        return p2 and p2.knockbackAt and TimeSince(p2.knockbackAt)>=150 or false\n    elseif name==\"sigmaTower\" then\n        return data.topGuideSigma and data.topGuideSigma.towerHit~=nil or false\n    elseif name==\"sigmaBlades\" then\n        local at=data.topSigmaBladesResolved\n        return (type(at)==\"number\" and at>=868.7 and at<=timer+0.25) or timer>=874.2\n    elseif name==\"p6protean1\" then\n        local at=data.topP6FirstProteanResolved\n        return type(at)==\"number\" and at>=1237.5 and at<=timer+0.25 or false\n    elseif name==\"sigmaSpread\" then\n        return data.topGuideSigma and data.topGuideSigma.spreadResolved~=nil or false\n    elseif name==\"p6arrow1\" or name==\"p6arrow2\" then\n        local wave=data.topGuideArrows and data.topGuideArrows[name==\"p6arrow1\" and 1 or 2]\n        return wave and wave.complete==true or false\n    elseif name==\"p6yellow1\" or name==\"p6yellow2\" then\n        local path=data.topGuideP6Path and data.topGuideP6Path[name==\"p6yellow1\" and 1 or 2]\n        return path and path.step>=6 or false\n    end\n    return false\nend\nlocal winner\nfor key,guide in pairs(guides) do\n    local p=guide.point\n    local endTime=guide.endTime\n    -- The unique second Wave Cannon node is 116.8s; also retire any pre-fix cached point.\n    if guide.owner==\"145bf842-4691-9e80-b013-69e0f6042fa4\" then endTime=math.min(endTime,117.0) end\n    -- Firewall resolves at the unique 206.4s node; replay may omit the filter status entries.\n    if guide.owner==\"top-p2-firewall\" then endTime=math.min(endTime,206.4) end\n    local stale=timer>=endTime or (data.topMuAiFrameStage and guide.stage<data.topMuAiFrameStage)\n    local invalid=not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z\n    if stale or invalid or (guide.untilSignal and signal(guide.untilSignal)) then\n        guides[key]=nil\n    elseif timer>=guide.startTime and signal(guide.after) then\n        if not winner or guide.stage<winner.stage or (guide.stage==winner.stage and key<winner.owner) then winner=guide end\n    end\nend\nif not winner or not MuAiGuide or type(MuAiGuide.FrameDirect)~=\"function\" then return end\ndata.topMuAiFrameStage=winner.stage\n-- This is the only movement line drawn for the local player in this profile.\nif MuAiGuide.FrameDirect(winner.point.x,winner.point.z)==true and data.topMuAiFrameLastOwner~=winner.owner then\n    data.topMuAiFrameLastOwner=winner.owner\n    d(\"[MuAI TOP] 单一MuAi帧指路已显示: \"..winner.name..\" / \"..winner.owner)\nend\n",
				executeType = 2,
				mechanicTime = 15,
				name = "全机制动态指路 - MuAi帧显示",
				timeRange = true,
				timelineIndex = 3,
				timerEndOffset = 1341.7,
				timerStartOffset = -1,
				uuid = "1cea5f36-c46d-5c3d-94db-c7cabfa48627",
				version = 2.1,
			},
		},
	},
	[15] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "a72180e7-10c7-9025-bae0-2a00d01e3bc7",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_56730491_cc3f2e03\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_56730491_cc3f2e03 = trState\nend\ntrState.lastTimer = trTime\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    trState.guideStarted=trState.guideStarted or Now()\n    trState.guideStartTimer=trState.guideStartTimer or TensorReactions_CurrentTimer\n    trState.guideName=name\n    trState.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-trState.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if trState.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..trState.guideWait) end\n        data.MuAiGuideTopQueue_56730491_cc3f2e03 = nil; self.used = true\n        return false\n    end\n    if trState.guidePulse and TimeSince(trState.guidePulse)<150 then return false end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    trState.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if trState.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(trState.guideName)..\" 等待: \"..reason) end\n    trState.guideWait=reason\nend\nlocal function top_orders(party, cache)\n    local out, pairsByNumber = {}, {{},{},{},{}}\n    for i,e in ipairs(party) do\n        local found=cache and cache[e.id]\n        if not found then\n            for n,b in ipairs(numberBuffs) do\n                if TensorCore.hasBuff(e,b) then\n                    if found then return nil end\n                    found=n\n                end\n            end\n        end\n        if not pairsByNumber[found] then return nil end\n        out[i]={order=found}\n        table.insert(pairsByNumber[found],i)\n    end\n    for _,pair in ipairs(pairsByNumber) do\n        if #pair~=2 then return nil end\n        out[pair[1]].group,out[pair[2]].group=1,2\n    end\n    return out\nend\nlocal function top_p1Snapshot(stage)\n    if trState.orders then return true end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return false end\n    local input=data.topGuideP1 and data.topGuideP1[stage]\n    local orders=top_orders(party,input and input.orders)\n    if not orders then top_wait(\"八人麻将编号未齐\") return false end\n    local byID,slots={},{}\n    for i,e in ipairs(party) do byID[e.id],slots[e.id]=orders[i].order,i end\n    if input then input.orders=byID end\n    trState.orders,trState.mine,trState.slots=orders,mine,slots\n    return true\nend\nlocal function top_aoes(ids)\n    local out={}\n    pulseAOEs=pulseAOEs or Argus.getCurrentAOEs() or {}\n    for _,a in pairs(pulseAOEs) do\n        if ids[a.aoeID] and a.x and a.z and a.startTime and a.duration then out[#out+1]=a end\n    end\n    table.sort(out,function(a,b)\n        if a.startTime==b.startTime then return (a.entityID or 0)<(b.entityID or 0) end\n        return a.startTime<b.startTime\n    end)\n    return out\nend\nlocal function top_pantoStart()\n    if not top_begin(\"P1 全能之主编号及首火\",10500) then return end\n    local state=data.topGuideP1 and data.topGuideP1.panto\n    if not state then return end\n    local numbered=top_p1Snapshot(\"panto\")\n    if not state.firstFlame then\n        local first=top_aoes({[31501]=true})[1]\n        if first and first.heading then state.firstFlame={h=first.heading,t=first.startTime,timer=TensorReactions_CurrentTimer-TimeSince(first.startTime)/1000} end\n    end\n    if numbered and state.firstFlame then data.MuAiGuideTopQueue_56730491_cc3f2e03 = nil; self.used = true end\nend\ntop_pantoStart()\n",
							name = "动态指路",
							uuid = "cc3f2e03-6e44-cdec-bc6a-7ac9d1d7def6",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 69.2,
				name = "P1 全能之主 - 首轮火喷接收",
				timeRange = true,
				timelineIndex = 15,
				timerEndOffset = 9,
				timerStartOffset = -1.5,
				uuid = "56730491-9e08-b830-bfa8-fe20e00a70e6",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Native timeline windows: 81.3 / 87.3 / 93.3 / 99.3, not observed player movement.\nlocal windowStart,windowEnd=71.2,81.3\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<windowStart or timer>=windowEnd then return end\nlocal owner=\"7e397497-8a54-43af-bf79-9505cc8a2787\"\nlocal input=data.topGuideP1 and data.topGuideP1.panto\nlocal state=data.topPantoFixed\nif not state or state.version~=1 or state.input~=input then\n    state={version=1,input=input}\n    data.topPantoFixed=state\nend\n-- The draw reaction keeps FrameDirect continuous. This publisher does no geometry work\n-- between timeline boundaries, including while a replay is paused.\nif state.from and timer>=state.from and timer<state.nextAt then return end\nlocal pi=math.pi\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if state.wait~=reason then d(\"[MuAI TOP] P1 全能固定步进 等待: \"..reason) end\n    state.wait=reason\nend\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nif not state.layout then\n    if state.attempt and TimeSince(state.attempt)<150 then return end\n    state.attempt=Now()\n    local me=MuAiGuide.GetPlayer()\n    local party=MuAiGuide.Party\n    if not input or not me or not party then wait(\"首轮编号与职责暂未就绪\");return end\n    if not state.mine then\n        local pairsByOrder={{},{},{},{}}\n        local ids,orders={},{}\n        local roles={\"H1\",\"MT\",\"ST\",\"D1\",\"D2\",\"D3\",\"D4\",\"H2\"}\n        for i,role in ipairs(roles) do\n            local id=party[role] and party[role].id\n            if not id or ids[id] then wait(\"MuAi八人职责未齐\");return end\n            ids[id]=true\n            local order=input.orders and input.orders[id]\n            if not order then\n                local e=TensorCore.mGetEntity(id)\n                if not e then wait(\"编号实体暂不可用\");return end\n                for n,b in ipairs({3424,3495,3496,3497}) do\n                    if TensorCore.hasBuff(e,b) then order=n;break end\n                end\n            end\n            if not pairsByOrder[order] then wait(\"八人全能编号未齐\");return end\n            orders[i]={order=order,id=id}\n            table.insert(pairsByOrder[order],i)\n        end\n        for _,pair in ipairs(pairsByOrder) do\n            if #pair~=2 then wait(\"每号两人尚未收齐\");return end\n            orders[pair[1]].group,orders[pair[2]].group=1,2\n        end\n        for _,p in ipairs(orders) do if p.id==me.id then state.mine=p;break end end\n        if not state.mine then wait(\"本人不在当前职责中\");return end\n    end\n    local first=input.firstFlame\n    local old=data.topPantoGuide\n    -- Carry verified layout facts across this hot edit, not the old phase machine.\n    if not state.rotation and first and old and old.firstFlame==first then state.rotation=old.rotation end\n    local aoes\n    if not first or not state.rotation then\n        aoes=Argus.getCurrentAOEs() or {}\n        for _,a in pairs(aoes) do\n            if a.aoeID==31501 and a.heading and a.startTime then\n                first=first or {h=a.heading,t=a.startTime,timer=timer-TimeSince(a.startTime)/1000}\n            end\n            if not state.rotation and (a.aoeID==31501 or a.aoeID==32368) and a.heading and a.startTime then\n                for _,b in pairs(aoes) do\n                    if (b.aoeID==31501 or b.aoeID==32368) and b.heading and b.startTime\n                        and a.startTime>b.startTime+1000 then\n                        local diff=(b.heading-a.heading+pi/2)%pi-pi/2\n                        if math.abs(math.abs(diff)-pi/6)<0.08 then state.rotation=diff>0 and 1 or -1;break end\n                    end\n                end\n            end\n        end\n        if not first and state.rotation then\n            for _,a in pairs(aoes) do\n                if a.aoeID==32368 and a.heading and a.startTime then\n                    local born=timer-TimeSince(a.startTime)/1000\n                    local step=math.floor((born-71.3)/2+0.5)\n                    if step>=1 and step<=13 and math.abs(born-(71.3+2*step))<0.5 then\n                        first={h=a.heading+state.rotation*step*pi/6,timer=71.3};break\n                    end\n                end\n            end\n        end\n    end\n    if not first then wait(\"首火方向暂缺\");return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=7695\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15708 then boss=e;break end\n    end\n    if not boss or type(boss.hitradius)~=\"number\" or boss.hitradius<10 then wait(\"Boss圆心暂缺\");return end\n    local fire=pi-first.h\n    local northSafe=math.abs(delta(fire,0))>pi/6 and math.abs(delta(fire,pi))>pi/6\n    local high=northSafe and 0 or 3*pi/2\n    local base=fire+pi/2\n    if math.abs(delta(base,high))>pi/2 then base=base+pi end\n    state.base=base+(state.mine.group-1)*pi\n    state.center={x=boss.pos.x,z=boss.pos.z}\n    state.ring=boss.hitradius\n    state.layout=state.rotation~=nil\nend\nlocal mode,angle,radius,nextAt\nlocal order=state.mine.order\nlocal due=({81.3,87.3,93.3,99.3})[order]\nlocal function stack(at)\n    local step=math.max(0,math.min(12,math.floor((at-78.5)/2)+1))\n    return state.base+state.rotation*step*pi/6,step<12 and 78.5+step*2 or 103\nend\nlocal function front(at)\n    local step=math.max(0,math.floor((at-75.35)/2)+1)\n    return state.base+state.rotation*(56*pi/180+step*pi/6),75.35+step*2\nend\nif not state.layout then\n    mode,angle,radius,nextAt=\"起跑分组\",state.base,state.ring,timer+0.15\nelse\n    -- Puddles stop before wave 4: there is no post-wave-4 puddle to wait for.\n    local returnAt=due+(order==4 and 0.10 or 1.65)\n    if order>1 and timer<due-5 then\n        mode=\"随队分摊\";angle,nextAt=stack(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-5)\n    elseif order>1 and timer<due-4.4 then\n        mode=\"内侧放圈\";angle=stack(due-5);radius=6;nextAt=due-4.4\n    elseif timer<due-2.4 then\n        mode=\"前火贴圈\";angle,nextAt=front(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-2.4)\n    elseif timer<due+0.10 then\n        mode=\"场边分散\";angle=front(due-2.4);radius=18.8;nextAt=due+0.10\n    elseif timer<returnAt then\n        mode=\"外侧归队放圈\";angle=front(due-2.4)-state.rotation*pi/6;radius=19.0;nextAt=returnAt\n    else\n        mode=\"归队分摊\";angle,nextAt=stack(timer);radius=state.ring\n    end\nend\nnextAt=math.min(nextAt,windowEnd)\nlocal center=state.center\nlocal sx,cz=math.sin(angle),math.cos(angle)\nif mode==\"场边分散\" or mode==\"外侧归队放圈\" then\n    -- Fixed ray/arena-circle intersection preserves the fire-relative angle even if\n    -- the boss was pulled off centre. No AOE checks or candidate search are needed.\n    local dx,dz=center.x-100,center.z-100\n    local projection=dx*sx-dz*cz\n    radius=-projection+math.sqrt(radius*radius-dx*dx-dz*dz+projection*projection)\nend\nlocal point={x=center.x+sx*radius,y=0,z=center.z-cz*radius}\nlocal key=\"第\"..order..\"轮 - \"..mode\ndata.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\ndata.topMuAiFrameGuides[owner]={owner=owner,name=\"P1 全能之主 - 固定步进\",key=key,\n    point=point,startTime=timer,endTime=nextAt,stage=71.2,issued=timer}\nstate.from,state.nextAt=timer,nextAt\nstate.wait=nil\nd(string.format(\"[MuAI TOP] P1 全能固定步进 %s -> %.3f,%.3f (至 %.2f)\",key,point.x,point.z,nextAt))\n",
				executeType = 2,
				mechanicTime = 69.2,
				name = "P1 全能之主 - 第1轮固定步进",
				timeRange = true,
				timelineIndex = 15,
				timerEndOffset = 12.1,
				timerStartOffset = 2,
				uuid = "7e397497-8a54-43af-bf79-9505cc8a2787",
				version = 2.1,
			},
		},
	},
	[17] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "7ba8f045-5853-9a2e-966c-86b8f8bd95e1",
			},
			objectType = "folder",
		},
	},
	[19] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "ff374c14-260d-342d-8e22-940258c9a367",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Native timeline windows: 81.3 / 87.3 / 93.3 / 99.3, not observed player movement.\nlocal windowStart,windowEnd=81.3,87.3\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<windowStart or timer>=windowEnd then return end\nlocal owner=\"7e397497-8a54-43af-bf79-9505cc8a2787\"\nlocal input=data.topGuideP1 and data.topGuideP1.panto\nlocal state=data.topPantoFixed\nif not state or state.version~=1 or state.input~=input then\n    state={version=1,input=input}\n    data.topPantoFixed=state\nend\n-- The draw reaction keeps FrameDirect continuous. This publisher does no geometry work\n-- between timeline boundaries, including while a replay is paused.\nif state.from and timer>=state.from and timer<state.nextAt then return end\nlocal pi=math.pi\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if state.wait~=reason then d(\"[MuAI TOP] P1 全能固定步进 等待: \"..reason) end\n    state.wait=reason\nend\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nif not state.layout then\n    if state.attempt and TimeSince(state.attempt)<150 then return end\n    state.attempt=Now()\n    local me=MuAiGuide.GetPlayer()\n    local party=MuAiGuide.Party\n    if not input or not me or not party then wait(\"首轮编号与职责暂未就绪\");return end\n    if not state.mine then\n        local pairsByOrder={{},{},{},{}}\n        local ids,orders={},{}\n        local roles={\"H1\",\"MT\",\"ST\",\"D1\",\"D2\",\"D3\",\"D4\",\"H2\"}\n        for i,role in ipairs(roles) do\n            local id=party[role] and party[role].id\n            if not id or ids[id] then wait(\"MuAi八人职责未齐\");return end\n            ids[id]=true\n            local order=input.orders and input.orders[id]\n            if not order then\n                local e=TensorCore.mGetEntity(id)\n                if not e then wait(\"编号实体暂不可用\");return end\n                for n,b in ipairs({3424,3495,3496,3497}) do\n                    if TensorCore.hasBuff(e,b) then order=n;break end\n                end\n            end\n            if not pairsByOrder[order] then wait(\"八人全能编号未齐\");return end\n            orders[i]={order=order,id=id}\n            table.insert(pairsByOrder[order],i)\n        end\n        for _,pair in ipairs(pairsByOrder) do\n            if #pair~=2 then wait(\"每号两人尚未收齐\");return end\n            orders[pair[1]].group,orders[pair[2]].group=1,2\n        end\n        for _,p in ipairs(orders) do if p.id==me.id then state.mine=p;break end end\n        if not state.mine then wait(\"本人不在当前职责中\");return end\n    end\n    local first=input.firstFlame\n    local old=data.topPantoGuide\n    -- Carry verified layout facts across this hot edit, not the old phase machine.\n    if not state.rotation and first and old and old.firstFlame==first then state.rotation=old.rotation end\n    local aoes\n    if not first or not state.rotation then\n        aoes=Argus.getCurrentAOEs() or {}\n        for _,a in pairs(aoes) do\n            if a.aoeID==31501 and a.heading and a.startTime then\n                first=first or {h=a.heading,t=a.startTime,timer=timer-TimeSince(a.startTime)/1000}\n            end\n            if not state.rotation and (a.aoeID==31501 or a.aoeID==32368) and a.heading and a.startTime then\n                for _,b in pairs(aoes) do\n                    if (b.aoeID==31501 or b.aoeID==32368) and b.heading and b.startTime\n                        and a.startTime>b.startTime+1000 then\n                        local diff=(b.heading-a.heading+pi/2)%pi-pi/2\n                        if math.abs(math.abs(diff)-pi/6)<0.08 then state.rotation=diff>0 and 1 or -1;break end\n                    end\n                end\n            end\n        end\n        if not first and state.rotation then\n            for _,a in pairs(aoes) do\n                if a.aoeID==32368 and a.heading and a.startTime then\n                    local born=timer-TimeSince(a.startTime)/1000\n                    local step=math.floor((born-71.3)/2+0.5)\n                    if step>=1 and step<=13 and math.abs(born-(71.3+2*step))<0.5 then\n                        first={h=a.heading+state.rotation*step*pi/6,timer=71.3};break\n                    end\n                end\n            end\n        end\n    end\n    if not first then wait(\"首火方向暂缺\");return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=7695\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15708 then boss=e;break end\n    end\n    if not boss or type(boss.hitradius)~=\"number\" or boss.hitradius<10 then wait(\"Boss圆心暂缺\");return end\n    local fire=pi-first.h\n    local northSafe=math.abs(delta(fire,0))>pi/6 and math.abs(delta(fire,pi))>pi/6\n    local high=northSafe and 0 or 3*pi/2\n    local base=fire+pi/2\n    if math.abs(delta(base,high))>pi/2 then base=base+pi end\n    state.base=base+(state.mine.group-1)*pi\n    state.center={x=boss.pos.x,z=boss.pos.z}\n    state.ring=boss.hitradius\n    state.layout=state.rotation~=nil\nend\nlocal mode,angle,radius,nextAt\nlocal order=state.mine.order\nlocal due=({81.3,87.3,93.3,99.3})[order]\nlocal function stack(at)\n    local step=math.max(0,math.min(12,math.floor((at-78.5)/2)+1))\n    return state.base+state.rotation*step*pi/6,step<12 and 78.5+step*2 or 103\nend\nlocal function front(at)\n    local step=math.max(0,math.floor((at-75.35)/2)+1)\n    return state.base+state.rotation*(56*pi/180+step*pi/6),75.35+step*2\nend\nif not state.layout then\n    mode,angle,radius,nextAt=\"起跑分组\",state.base,state.ring,timer+0.15\nelse\n    -- Puddles stop before wave 4: there is no post-wave-4 puddle to wait for.\n    local returnAt=due+(order==4 and 0.10 or 1.65)\n    if order>1 and timer<due-5 then\n        mode=\"随队分摊\";angle,nextAt=stack(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-5)\n    elseif order>1 and timer<due-4.4 then\n        mode=\"内侧放圈\";angle=stack(due-5);radius=6;nextAt=due-4.4\n    elseif timer<due-2.4 then\n        mode=\"前火贴圈\";angle,nextAt=front(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-2.4)\n    elseif timer<due+0.10 then\n        mode=\"场边分散\";angle=front(due-2.4);radius=18.8;nextAt=due+0.10\n    elseif timer<returnAt then\n        mode=\"外侧归队放圈\";angle=front(due-2.4)-state.rotation*pi/6;radius=19.0;nextAt=returnAt\n    else\n        mode=\"归队分摊\";angle,nextAt=stack(timer);radius=state.ring\n    end\nend\nnextAt=math.min(nextAt,windowEnd)\nlocal center=state.center\nlocal sx,cz=math.sin(angle),math.cos(angle)\nif mode==\"场边分散\" or mode==\"外侧归队放圈\" then\n    -- Fixed ray/arena-circle intersection preserves the fire-relative angle even if\n    -- the boss was pulled off centre. No AOE checks or candidate search are needed.\n    local dx,dz=center.x-100,center.z-100\n    local projection=dx*sx-dz*cz\n    radius=-projection+math.sqrt(radius*radius-dx*dx-dz*dz+projection*projection)\nend\nlocal point={x=center.x+sx*radius,y=0,z=center.z-cz*radius}\nlocal key=\"第\"..order..\"轮 - \"..mode\ndata.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\ndata.topMuAiFrameGuides[owner]={owner=owner,name=\"P1 全能之主 - 固定步进\",key=key,\n    point=point,startTime=timer,endTime=nextAt,stage=71.2,issued=timer}\nstate.from,state.nextAt=timer,nextAt\nstate.wait=nil\nd(string.format(\"[MuAI TOP] P1 全能固定步进 %s -> %.3f,%.3f (至 %.2f)\",key,point.x,point.z,nextAt))\n",
				executeType = 2,
				mechanicTime = 87.3,
				name = "P1 全能之主 - 第2轮固定步进",
				timeRange = true,
				timelineIndex = 19,
				timerStartOffset = -6,
				uuid = "30436967-8afe-4c76-9822-2eae0cff06eb",
				version = 2.1,
			},
		},
	},
	[21] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "2fdb0d38-af2f-9670-a65a-683957df4507",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Native timeline windows: 81.3 / 87.3 / 93.3 / 99.3, not observed player movement.\nlocal windowStart,windowEnd=87.3,93.3\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<windowStart or timer>=windowEnd then return end\nlocal owner=\"7e397497-8a54-43af-bf79-9505cc8a2787\"\nlocal input=data.topGuideP1 and data.topGuideP1.panto\nlocal state=data.topPantoFixed\nif not state or state.version~=1 or state.input~=input then\n    state={version=1,input=input}\n    data.topPantoFixed=state\nend\n-- The draw reaction keeps FrameDirect continuous. This publisher does no geometry work\n-- between timeline boundaries, including while a replay is paused.\nif state.from and timer>=state.from and timer<state.nextAt then return end\nlocal pi=math.pi\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if state.wait~=reason then d(\"[MuAI TOP] P1 全能固定步进 等待: \"..reason) end\n    state.wait=reason\nend\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nif not state.layout then\n    if state.attempt and TimeSince(state.attempt)<150 then return end\n    state.attempt=Now()\n    local me=MuAiGuide.GetPlayer()\n    local party=MuAiGuide.Party\n    if not input or not me or not party then wait(\"首轮编号与职责暂未就绪\");return end\n    if not state.mine then\n        local pairsByOrder={{},{},{},{}}\n        local ids,orders={},{}\n        local roles={\"H1\",\"MT\",\"ST\",\"D1\",\"D2\",\"D3\",\"D4\",\"H2\"}\n        for i,role in ipairs(roles) do\n            local id=party[role] and party[role].id\n            if not id or ids[id] then wait(\"MuAi八人职责未齐\");return end\n            ids[id]=true\n            local order=input.orders and input.orders[id]\n            if not order then\n                local e=TensorCore.mGetEntity(id)\n                if not e then wait(\"编号实体暂不可用\");return end\n                for n,b in ipairs({3424,3495,3496,3497}) do\n                    if TensorCore.hasBuff(e,b) then order=n;break end\n                end\n            end\n            if not pairsByOrder[order] then wait(\"八人全能编号未齐\");return end\n            orders[i]={order=order,id=id}\n            table.insert(pairsByOrder[order],i)\n        end\n        for _,pair in ipairs(pairsByOrder) do\n            if #pair~=2 then wait(\"每号两人尚未收齐\");return end\n            orders[pair[1]].group,orders[pair[2]].group=1,2\n        end\n        for _,p in ipairs(orders) do if p.id==me.id then state.mine=p;break end end\n        if not state.mine then wait(\"本人不在当前职责中\");return end\n    end\n    local first=input.firstFlame\n    local old=data.topPantoGuide\n    -- Carry verified layout facts across this hot edit, not the old phase machine.\n    if not state.rotation and first and old and old.firstFlame==first then state.rotation=old.rotation end\n    local aoes\n    if not first or not state.rotation then\n        aoes=Argus.getCurrentAOEs() or {}\n        for _,a in pairs(aoes) do\n            if a.aoeID==31501 and a.heading and a.startTime then\n                first=first or {h=a.heading,t=a.startTime,timer=timer-TimeSince(a.startTime)/1000}\n            end\n            if not state.rotation and (a.aoeID==31501 or a.aoeID==32368) and a.heading and a.startTime then\n                for _,b in pairs(aoes) do\n                    if (b.aoeID==31501 or b.aoeID==32368) and b.heading and b.startTime\n                        and a.startTime>b.startTime+1000 then\n                        local diff=(b.heading-a.heading+pi/2)%pi-pi/2\n                        if math.abs(math.abs(diff)-pi/6)<0.08 then state.rotation=diff>0 and 1 or -1;break end\n                    end\n                end\n            end\n        end\n        if not first and state.rotation then\n            for _,a in pairs(aoes) do\n                if a.aoeID==32368 and a.heading and a.startTime then\n                    local born=timer-TimeSince(a.startTime)/1000\n                    local step=math.floor((born-71.3)/2+0.5)\n                    if step>=1 and step<=13 and math.abs(born-(71.3+2*step))<0.5 then\n                        first={h=a.heading+state.rotation*step*pi/6,timer=71.3};break\n                    end\n                end\n            end\n        end\n    end\n    if not first then wait(\"首火方向暂缺\");return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=7695\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15708 then boss=e;break end\n    end\n    if not boss or type(boss.hitradius)~=\"number\" or boss.hitradius<10 then wait(\"Boss圆心暂缺\");return end\n    local fire=pi-first.h\n    local northSafe=math.abs(delta(fire,0))>pi/6 and math.abs(delta(fire,pi))>pi/6\n    local high=northSafe and 0 or 3*pi/2\n    local base=fire+pi/2\n    if math.abs(delta(base,high))>pi/2 then base=base+pi end\n    state.base=base+(state.mine.group-1)*pi\n    state.center={x=boss.pos.x,z=boss.pos.z}\n    state.ring=boss.hitradius\n    state.layout=state.rotation~=nil\nend\nlocal mode,angle,radius,nextAt\nlocal order=state.mine.order\nlocal due=({81.3,87.3,93.3,99.3})[order]\nlocal function stack(at)\n    local step=math.max(0,math.min(12,math.floor((at-78.5)/2)+1))\n    return state.base+state.rotation*step*pi/6,step<12 and 78.5+step*2 or 103\nend\nlocal function front(at)\n    local step=math.max(0,math.floor((at-75.35)/2)+1)\n    return state.base+state.rotation*(56*pi/180+step*pi/6),75.35+step*2\nend\nif not state.layout then\n    mode,angle,radius,nextAt=\"起跑分组\",state.base,state.ring,timer+0.15\nelse\n    -- Puddles stop before wave 4: there is no post-wave-4 puddle to wait for.\n    local returnAt=due+(order==4 and 0.10 or 1.65)\n    if order>1 and timer<due-5 then\n        mode=\"随队分摊\";angle,nextAt=stack(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-5)\n    elseif order>1 and timer<due-4.4 then\n        mode=\"内侧放圈\";angle=stack(due-5);radius=6;nextAt=due-4.4\n    elseif timer<due-2.4 then\n        mode=\"前火贴圈\";angle,nextAt=front(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-2.4)\n    elseif timer<due+0.10 then\n        mode=\"场边分散\";angle=front(due-2.4);radius=18.8;nextAt=due+0.10\n    elseif timer<returnAt then\n        mode=\"外侧归队放圈\";angle=front(due-2.4)-state.rotation*pi/6;radius=19.0;nextAt=returnAt\n    else\n        mode=\"归队分摊\";angle,nextAt=stack(timer);radius=state.ring\n    end\nend\nnextAt=math.min(nextAt,windowEnd)\nlocal center=state.center\nlocal sx,cz=math.sin(angle),math.cos(angle)\nif mode==\"场边分散\" or mode==\"外侧归队放圈\" then\n    -- Fixed ray/arena-circle intersection preserves the fire-relative angle even if\n    -- the boss was pulled off centre. No AOE checks or candidate search are needed.\n    local dx,dz=center.x-100,center.z-100\n    local projection=dx*sx-dz*cz\n    radius=-projection+math.sqrt(radius*radius-dx*dx-dz*dz+projection*projection)\nend\nlocal point={x=center.x+sx*radius,y=0,z=center.z-cz*radius}\nlocal key=\"第\"..order..\"轮 - \"..mode\ndata.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\ndata.topMuAiFrameGuides[owner]={owner=owner,name=\"P1 全能之主 - 固定步进\",key=key,\n    point=point,startTime=timer,endTime=nextAt,stage=71.2,issued=timer}\nstate.from,state.nextAt=timer,nextAt\nstate.wait=nil\nd(string.format(\"[MuAI TOP] P1 全能固定步进 %s -> %.3f,%.3f (至 %.2f)\",key,point.x,point.z,nextAt))\n",
				executeType = 2,
				mechanicTime = 93.3,
				name = "P1 全能之主 - 第3轮固定步进",
				timeRange = true,
				timelineIndex = 21,
				timerStartOffset = -6,
				uuid = "75dc4b7e-cb6c-d29c-b191-b8f84527127e",
				version = 2.1,
			},
		},
	},
	[23] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "f1c48e7b-32b8-b37c-a3fa-ae2c27db178c",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Native timeline windows: 81.3 / 87.3 / 93.3 / 99.3, not observed player movement.\nlocal windowStart,windowEnd=93.3,103.0\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<windowStart or timer>=windowEnd then return end\nlocal owner=\"7e397497-8a54-43af-bf79-9505cc8a2787\"\nlocal input=data.topGuideP1 and data.topGuideP1.panto\nlocal state=data.topPantoFixed\nif not state or state.version~=1 or state.input~=input then\n    state={version=1,input=input}\n    data.topPantoFixed=state\nend\n-- The draw reaction keeps FrameDirect continuous. This publisher does no geometry work\n-- between timeline boundaries, including while a replay is paused.\nif state.from and timer>=state.from and timer<state.nextAt then return end\nlocal pi=math.pi\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if state.wait~=reason then d(\"[MuAI TOP] P1 全能固定步进 等待: \"..reason) end\n    state.wait=reason\nend\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nif not state.layout then\n    if state.attempt and TimeSince(state.attempt)<150 then return end\n    state.attempt=Now()\n    local me=MuAiGuide.GetPlayer()\n    local party=MuAiGuide.Party\n    if not input or not me or not party then wait(\"首轮编号与职责暂未就绪\");return end\n    if not state.mine then\n        local pairsByOrder={{},{},{},{}}\n        local ids,orders={},{}\n        local roles={\"H1\",\"MT\",\"ST\",\"D1\",\"D2\",\"D3\",\"D4\",\"H2\"}\n        for i,role in ipairs(roles) do\n            local id=party[role] and party[role].id\n            if not id or ids[id] then wait(\"MuAi八人职责未齐\");return end\n            ids[id]=true\n            local order=input.orders and input.orders[id]\n            if not order then\n                local e=TensorCore.mGetEntity(id)\n                if not e then wait(\"编号实体暂不可用\");return end\n                for n,b in ipairs({3424,3495,3496,3497}) do\n                    if TensorCore.hasBuff(e,b) then order=n;break end\n                end\n            end\n            if not pairsByOrder[order] then wait(\"八人全能编号未齐\");return end\n            orders[i]={order=order,id=id}\n            table.insert(pairsByOrder[order],i)\n        end\n        for _,pair in ipairs(pairsByOrder) do\n            if #pair~=2 then wait(\"每号两人尚未收齐\");return end\n            orders[pair[1]].group,orders[pair[2]].group=1,2\n        end\n        for _,p in ipairs(orders) do if p.id==me.id then state.mine=p;break end end\n        if not state.mine then wait(\"本人不在当前职责中\");return end\n    end\n    local first=input.firstFlame\n    local old=data.topPantoGuide\n    -- Carry verified layout facts across this hot edit, not the old phase machine.\n    if not state.rotation and first and old and old.firstFlame==first then state.rotation=old.rotation end\n    local aoes\n    if not first or not state.rotation then\n        aoes=Argus.getCurrentAOEs() or {}\n        for _,a in pairs(aoes) do\n            if a.aoeID==31501 and a.heading and a.startTime then\n                first=first or {h=a.heading,t=a.startTime,timer=timer-TimeSince(a.startTime)/1000}\n            end\n            if not state.rotation and (a.aoeID==31501 or a.aoeID==32368) and a.heading and a.startTime then\n                for _,b in pairs(aoes) do\n                    if (b.aoeID==31501 or b.aoeID==32368) and b.heading and b.startTime\n                        and a.startTime>b.startTime+1000 then\n                        local diff=(b.heading-a.heading+pi/2)%pi-pi/2\n                        if math.abs(math.abs(diff)-pi/6)<0.08 then state.rotation=diff>0 and 1 or -1;break end\n                    end\n                end\n            end\n        end\n        if not first and state.rotation then\n            for _,a in pairs(aoes) do\n                if a.aoeID==32368 and a.heading and a.startTime then\n                    local born=timer-TimeSince(a.startTime)/1000\n                    local step=math.floor((born-71.3)/2+0.5)\n                    if step>=1 and step<=13 and math.abs(born-(71.3+2*step))<0.5 then\n                        first={h=a.heading+state.rotation*step*pi/6,timer=71.3};break\n                    end\n                end\n            end\n        end\n    end\n    if not first then wait(\"首火方向暂缺\");return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=7695\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15708 then boss=e;break end\n    end\n    if not boss or type(boss.hitradius)~=\"number\" or boss.hitradius<10 then wait(\"Boss圆心暂缺\");return end\n    local fire=pi-first.h\n    local northSafe=math.abs(delta(fire,0))>pi/6 and math.abs(delta(fire,pi))>pi/6\n    local high=northSafe and 0 or 3*pi/2\n    local base=fire+pi/2\n    if math.abs(delta(base,high))>pi/2 then base=base+pi end\n    state.base=base+(state.mine.group-1)*pi\n    state.center={x=boss.pos.x,z=boss.pos.z}\n    state.ring=boss.hitradius\n    state.layout=state.rotation~=nil\nend\nlocal mode,angle,radius,nextAt\nlocal order=state.mine.order\nlocal due=({81.3,87.3,93.3,99.3})[order]\nlocal function stack(at)\n    local step=math.max(0,math.min(12,math.floor((at-78.5)/2)+1))\n    return state.base+state.rotation*step*pi/6,step<12 and 78.5+step*2 or 103\nend\nlocal function front(at)\n    local step=math.max(0,math.floor((at-75.35)/2)+1)\n    return state.base+state.rotation*(56*pi/180+step*pi/6),75.35+step*2\nend\nif not state.layout then\n    mode,angle,radius,nextAt=\"起跑分组\",state.base,state.ring,timer+0.15\nelse\n    -- Puddles stop before wave 4: there is no post-wave-4 puddle to wait for.\n    local returnAt=due+(order==4 and 0.10 or 1.65)\n    if order>1 and timer<due-5 then\n        mode=\"随队分摊\";angle,nextAt=stack(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-5)\n    elseif order>1 and timer<due-4.4 then\n        mode=\"内侧放圈\";angle=stack(due-5);radius=6;nextAt=due-4.4\n    elseif timer<due-2.4 then\n        mode=\"前火贴圈\";angle,nextAt=front(timer);radius=state.ring\n        nextAt=math.min(nextAt,due-2.4)\n    elseif timer<due+0.10 then\n        mode=\"场边分散\";angle=front(due-2.4);radius=18.8;nextAt=due+0.10\n    elseif timer<returnAt then\n        mode=\"外侧归队放圈\";angle=front(due-2.4)-state.rotation*pi/6;radius=19.0;nextAt=returnAt\n    else\n        mode=\"归队分摊\";angle,nextAt=stack(timer);radius=state.ring\n    end\nend\nnextAt=math.min(nextAt,windowEnd)\nlocal center=state.center\nlocal sx,cz=math.sin(angle),math.cos(angle)\nif mode==\"场边分散\" or mode==\"外侧归队放圈\" then\n    -- Fixed ray/arena-circle intersection preserves the fire-relative angle even if\n    -- the boss was pulled off centre. No AOE checks or candidate search are needed.\n    local dx,dz=center.x-100,center.z-100\n    local projection=dx*sx-dz*cz\n    radius=-projection+math.sqrt(radius*radius-dx*dx-dz*dz+projection*projection)\nend\nlocal point={x=center.x+sx*radius,y=0,z=center.z-cz*radius}\nlocal key=\"第\"..order..\"轮 - \"..mode\ndata.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\ndata.topMuAiFrameGuides[owner]={owner=owner,name=\"P1 全能之主 - 固定步进\",key=key,\n    point=point,startTime=timer,endTime=nextAt,stage=71.2,issued=timer}\nstate.from,state.nextAt=timer,nextAt\nstate.wait=nil\nd(string.format(\"[MuAI TOP] P1 全能固定步进 %s -> %.3f,%.3f (至 %.2f)\",key,point.x,point.z,nextAt))\n",
				executeType = 2,
				mechanicTime = 99.3,
				name = "P1 全能之主 - 第4轮固定步进",
				timeRange = true,
				timelineIndex = 23,
				timerEndOffset = 3.7,
				timerStartOffset = -6,
				uuid = "811ebecc-2c9b-f0e3-8de2-e36f309d9e1f",
				version = 2.1,
			},
		},
	},
	[25] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "009e1418-9056-9346-bab6-517e80184eba",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_145bf842_04efdf4a\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_145bf842_04efdf4a = trState\nend\ntrState.lastTimer = trTime\nlocal top_frame_owner=\"145bf842-4691-9e80-b013-69e0f6042fa4\"\nlocal top_frame_name=\"P1 五连死刑和点名\"\nlocal top_frame_stage=103\nlocal top_frame_end=117\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    trState.guideStarted=trState.guideStarted or Now()\n    trState.guideStartTimer=trState.guideStartTimer or TensorReactions_CurrentTimer\n    trState.guideName=name\n    trState.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-trState.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if trState.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..trState.guideWait) end\n        data.MuAiGuideTopQueue_145bf842_04efdf4a = nil; self.used = true\n        return false\n    end\n    if trState.guidePulse and TimeSince(trState.guidePulse)<150 then return false end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    trState.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if trState.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(trState.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    trState.guideWait=reason\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(trState.guideStartTimer or timer)+trState.guideLifetime/1000)\n    if trState.guideUntil then finish=math.min(finish,trState.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if trState.guideShapes then\n        for _,uuid in ipairs(trState.guideShapes) do Argus.deleteTimedShape(uuid) end\n        trState.guideShapes=nil\n    end\n    local changed=trState.guideKey~=key or not trState.guidePoint or top_dist(p,trState.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=trState.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",trState.guideName,key,p.x,p.z)) end\n    trState.guideKey,trState.guidePoint=key,top_copy(p)\n    trState.guideDrawAt,trState.guideDrawLife=Now(),life\n    trState.guideWait=nil\n    return true\nend\nlocal function top_p1End()\n    if not top_begin(\"P1 五连死刑和激光点名\",19500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"targetable,contentid=7695\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15708 then\n            if boss then top_wait(\"欧米茄本体不唯一\") return end\n            boss=e\n        end\n    end\n    if not boss then top_wait(\"等待欧米茄本体\") return end\n    -- Six 11.5y spots span E -> S -> W at 36-degree spacing; tanks remain the two farthest.\n    local degrees={234,0,0,198,162,270,90,126}\n    local p=top_point(degrees[mine]*pi/180,11.5,boss.pos)\n    if mine==2 or mine==3 then\n        p={x=boss.pos.x+(mine==2 and -0.8 or 0.8),z=boss.pos.z-14.0}\n    end\n    if top_emit(\"职责分散\",p,trState.guideLifetime) then data.MuAiGuideTopQueue_145bf842_04efdf4a = nil; self.used = true end\nend\ntop_p1End()\n",
							name = "动态指路",
							uuid = "04efdf4a-785a-67cb-9b5b-15987ce90108",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 108,
				name = "P1 五连死刑和点名",
				timeRange = true,
				timelineIndex = 25,
				timerEndOffset = 9,
				timerStartOffset = -5,
				uuid = "145bf842-4691-9e80-b013-69e0f6042fa4",
				version = 2.1,
			},
		},
	},
	[31] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "58118892-0c38-df95-af7e-aeaad7ce3183",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<195.3 or timer>=206.4 then return end\nlocal state=data.topP2FirewallGuide\nif not state or timer<state.timer-0.25 then state={timer=timer};data.topP2FirewallGuide=state end\nstate.timer=timer\nif state.finished or (state.pulse and TimeSince(state.pulse)<150) then return end\nstate.pulse=Now()\nlocal owner=\"top-p2-firewall\"\nlocal function clear(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if state.reason~=reason then d(\"[MuAI TOP] P2防御程序: \"..reason);state.reason=reason end\nend\nlocal me=MuAiGuide.GetPlayer()\nif not me then clear(\"本人实体未就绪\");return end\nlocal role\nfor _,name in ipairs({\"H1\",\"MT\",\"ST\",\"D1\",\"D2\",\"D3\",\"D4\",\"H2\"}) do\n    if MuAiGuide.Party[name] and MuAiGuide.Party[name].id==me.id then role=name;break end\nend\nif not role then clear(\"本人MuAi职责未就绪\");return end\n-- Confirmed replay groups: ST / H1 / H2 / D3 -> M; MT / D1 / D2 / D4 -> F.\nlocal male=role==\"ST\" or role==\"H1\" or role==\"H2\" or role==\"D3\"\nlocal filterM,filterF=TensorCore.hasBuff(me,3499),TensorCore.hasBuff(me,3500)\nif filterM or filterF then\n    state.finished=true\n    clear((male and filterF or not male and filterM) and \"预定防火墙已确认\" or \"防火墙与预定不同, 诱导阶段已结束\")\n    return\nend\nlocal function find(content,model)\n    local found\n    for _,e in pairs(TensorCore.entityList(\"contentid=\"..content) or {}) do\n        if e.pos and Argus.getEntityModel(e)==model then\n            if found then return nil end\n            found=e\n        end\n    end\n    return found\nend\nlocal m,f=find(7633,15712),find(7634,15713)\nif not m or not f then clear(\"开场M/F本体未齐\");return end\nlocal target,other=male and m or f,male and f or m\nlocal dx,dz=target.pos.x-other.pos.x,target.pos.z-other.pos.z\nlocal distance=math.sqrt(dx*dx+dz*dz)\nif distance<1 then clear(\"M/F位置暂未分开\");return end\nlocal point={x=target.pos.x+dx/distance*2,z=target.pos.z+dz/distance*2}\ndata.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\ndata.topMuAiFrameGuides[owner]={owner=owner,name=\"P2 防御程序 - 靠近\"..(male and \"M\" or \"F\"),\n    point=point,startTime=timer,endTime=206.4,stage=195.3,issued=timer}\nstate.reason=nil\n",
				executeType = 2,
				mechanicTime = 202.3,
				name = "P2 防御程序 - M或F距离诱导",
				timeRange = true,
				timelineIndex = 31,
				timerEndOffset = 4.1,
				timerStartOffset = -7,
				uuid = "852e76ed-a294-750d-9100-13b8eab05d35",
				version = 2.1,
			},
		},
	},
	[36] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p2myPSmarker = eventArgs.markerID\nd(\"[MuAI TOP] P2本人标记: marker=\"..tostring(eventArgs.markerID)..\", entity=\"..tostring(eventArgs.entityID))\nself.used = true\n",
							conditions = 
							{
								
								{
									"ce2ecaa5-0c60-9c0c-bde2-6c2a9857b47c",
									true,
								},
								
								{
									"054de9f0-2326-51dd-99a8-a00728a42a82",
									true,
								},
							},
							gVar = "ACR_TensorMagnum2_CD",
							name = "记录本人协同标记",
							uuid = "d0c85201-3beb-5e54-ae53-55c92f5d32a6",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Party",
							conditionLua = "return eventArgs.entityID == TensorCore.mGetPlayer().id",
							conditionType = 10,
							dequeueIfLuaFalse = true,
							eventArgType = 2,
							name = "只接收本人标记",
							partyTargetType = "Event Entity",
							uuid = "054de9f0-2326-51dd-99a8-a00728a42a82",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Event",
							conditionLua = "return eventArgs.entityID == TensorCore.mGetPlayer().id",
							dequeueIfLuaFalse = true,
							eventArgType = 3,
							eventMarkerID = 416,
							markerIDList = 
							{
								416,
								417,
								418,
								419,
							},
							name = "协同程序标记",
							uuid = "ce2ecaa5-0c60-9c0c-bde2-6c2a9857b47c",
							version = 5,
						},
					},
				},
				eventType = 4,
				loop = true,
				mechanicTime = 233.9,
				name = "P2_分散指路_获取标记信息",
				timeRange = true,
				timelineIndex = 36,
				timerEndOffset = 10,
				timerStartOffset = -10,
				uuid = "90bad858-effb-86a9-ac69-93cf039027e1",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_e06ec460_6a13ad82\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_e06ec460_6a13ad82 = trState\nend\ntrState.lastTimer = trTime\ntrState.waitStarted = trState.waitStarted or Now()\nif TimeSince(trState.waitStarted) >= 2000 then\n    d(\"[MuAI TOP] P2左右分组跳过：连线、伙伴或职责未就绪\")\n    data.MuAiGuideTopQueue_e06ec460_6a13ad82 = nil; self.used = true\n    return\nend\nlocal player = TensorCore.mGetPlayer()\nlocal partnerID\nfor _, tether in pairs(Argus.getTethersOnEnt(player.id)) do\n    if tether.type == 222 then\n        if partnerID ~= nil and partnerID ~= tether.partnerid then\n            d(\"[MuAI TOP] P2左右分组跳过：连线伙伴不唯一\")\n            data.MuAiGuideTopQueue_e06ec460_6a13ad82 = nil; self.used = true\n            return\n        end\n        partnerID = tether.partnerid\n    end\nend\nif partnerID == nil then return end\nlocal partner = TensorCore.mGetEntity(partnerID)\nif partner == nil then return end\nlocal group\nif player.marker ~= nil and partner.marker ~= nil\n        and player.marker ~= 0 and partner.marker ~= 0 then\n    group = partner.marker < player.marker and \"right\" or \"left\"\nelse\n    local party = MuAiGuide.Party\n    local slots = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\n    local roles = {}\n    local ready = type(party) == \"table\"\n    if ready then\n        for index, slot in ipairs(slots) do\n            local member = party[slot]\n            local id = member and member.id\n            if type(id) ~= \"number\" or id <= 0 or roles[id] ~= nil then\n                ready = false\n                break\n            end\n            roles[id] = index\n        end\n    end\n    if not ready then return end\n    local ownOrder = roles[player.id]\n    local partnerOrder = roles[partner.id]\n    if ownOrder == nil or partnerOrder == nil then return end\n    group = ownOrder > partnerOrder and \"right\" or \"left\"\nend\ndata.p2partysynergygroup = group\ndata.MuAiGuideTopQueue_e06ec460_6a13ad82 = nil; self.used = true\n",
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "6a13ad82-98cf-a865-a6ae-f1de44c525bf",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				mechanicTime = 233.9,
				name = "P2_分散指路_判断左右",
				timeRange = true,
				timelineIndex = 36,
				timerEndOffset = 10,
				timerStartOffset = 2.2000000476837,
				uuid = "e06ec460-d8f5-e433-8acc-48e983509505",
				version = 2.1,
			},
			inheritedIndex = 2,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_ff032aa9_141fd41f\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_ff032aa9_141fd41f = trState\nend\ntrState.lastTimer = trTime\nlocal top_frame_owner=\"ff032aa9-82a0-b676-8354-0242905bf190\"\nlocal top_frame_name=\"P2_分散指路\"\nlocal top_frame_stage=236.9\nlocal top_frame_end=1000000000\nlocal top_frame_after=\"p2combo\"\nlocal top_frame_until=\"p2laser\"\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\ntrState.waitStarted = trState.waitStarted or Now()\nlocal elapsed = TimeSince(trState.waitStarted)\nif elapsed >= 2000 then\n    d(\"[MuAI TOP] P2分散指路跳过: \"..tostring(trState.waitReason or \"输入未就绪\")..\", group=\"..tostring(data.p2partysynergygroup)..\", marker=\"..tostring(data.p2myPSmarker))\n    data.MuAiGuideTopQueue_ff032aa9_141fd41f = nil; self.used = true\n    return\nend\nif data.p2partysynergygroup ~= \"left\" and data.p2partysynergygroup ~= \"right\" then\n    trState.waitReason = \"左右分组未就绪\"\n    return\nend\nlocal marker = data.p2myPSmarker\nif marker ~= 416 and marker ~= 417 and marker ~= 418 and marker ~= 419 then\n    trState.waitReason = \"本人标记未就绪\"\n    return\nend\nlocal drawTime = 13000 - elapsed\nif (data.partyIDsByName == nil) then\n    data.partyIDsByName = {}\n    for _, ent in pairs(TensorCore.getEntityGroupList(\"Party\")) do\n        data.partyIDsByName[ent.name] = ent.id\n    end\nend\n\nlocal p = TensorCore.mGetPlayer()\nlocal drawer = TensorCore.getStaticDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 0 / 255, 0.5), 2)\n-- 找到眼睛\nlocal eye\nfor _, ent in pairs(TensorCore.entityList(\"contentid=7640\")) do\n    local pos = ent.pos\n    if pos ~= nil then\n        local dx, dz = pos.x - 100, pos.z - 100\n        local distanceSquared = dx * dx + dz * dz\n        -- Optical Unit is an invisible helper; the mechanic places it 45y from center.\n        -- Reject its idle center position, while allowing the observed outer-ring positions.\n        if distanceSquared >= 1600 and distanceSquared <= 2500 then\n            if eye ~= nil then trState.waitReason = \"眼睛落点不唯一\"; return end\n            eye = ent\n        end\n    end\nend\nif eye == nil then trState.waitReason = \"眼睛落点未就绪\"; return end\nlocal eyePos = eye.pos\n\nlocal midglitch = TensorCore.hasBuff(p, 3427)\nlocal eye2centerH = TensorCore.getHeadingToTarget(eyePos, { x = 100, y = 0, z = 100 })\nlocal g1Positions, g2Positions = {}, {}\nlocal c1Positions, c2Positions = {}, {}\nif midglitch then\n    local eyeleftPos = TensorCore.getPosInDirection(eyePos, eye2centerH + math.pi / 2, 10.5)\n    local eyerightPos = TensorCore.getPosInDirection(eyePos, eye2centerH - math.pi / 2, 10.5)\n    local eyeleftPos1 = TensorCore.getPosInDirection(eyePos, eye2centerH + math.pi / 2, 10.5)\n    local eyerightPos1 = TensorCore.getPosInDirection(eyePos, eye2centerH - math.pi / 2, 10.5)\n    for i = 1, 4 do\n        table.insert(g2Positions, TensorCore.getPosInDirection(eyeleftPos, eye2centerH, 20 + i * 10))\n        table.insert(c2Positions, TensorCore.getPosInDirection(eyeleftPos1, eye2centerH, 20 + i * 10))\n        table.insert(g1Positions, TensorCore.getPosInDirection(eyerightPos, eye2centerH, 20 + i * 10))\n        table.insert(c1Positions, TensorCore.getPosInDirection(eyerightPos1, eye2centerH, 20 + i * 10))\n    end\nelse\n    for i = 1, 4 do\n        local lcurH = (eye2centerH + math.pi) + 30 / 180 * math.pi + (i - 1) * 41 / 180 * math.pi\n        local rcurH = (eye2centerH + math.pi) - 30 / 180 * math.pi - (i - 1) * 41 / 180 * math.pi\n        table.insert(g1Positions, TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, lcurH, 19.5))\n        table.insert(g2Positions, TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, rcurH, 19.5))\n        table.insert(c1Positions, TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, lcurH, 19.5))\n        table.insert(c2Positions, TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, rcurH, 19.5))\n    end\nend\n\nif data.DrawAllPos then\n    -- 绘制左分散点\n    TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, 0.3), 1):addTimedCircle(drawTime, c1Positions[1].x, 0, c1Positions[1].z, 1.3, 0, true, true)\n    TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 0 / 255, 255 / 255, 0.3), 1):addTimedCircle(drawTime, c1Positions[2].x, 0, c1Positions[2].z, 1.3, 0, true, true)\n    TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 0 / 255, 0.3), 1):addTimedCircle(drawTime, c1Positions[3].x, 0, c1Positions[3].z, 1.3, 0, true, true)\n    TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 255 / 255, 0.3), 1):addTimedCircle(drawTime, c1Positions[4].x, 0, c1Positions[4].z, 1.3, 0, true, true)\n    -- 绘制右侧分散点\n    if midglitch then\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[1].x, 0, c2Positions[1].z, 1.3, 0, true, true)\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 0 / 255, 255 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[2].x, 0, c2Positions[2].z, 1.3, 0, true, true)\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 0 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[3].x, 0, c2Positions[3].z, 1.3, 0, true, true)\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 255 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[4].x, 0, c2Positions[4].z, 1.3, 0, true, true)\n    else\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[4].x, 0, c2Positions[4].z, 1.3, 0, true, true)\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 0 / 255, 255 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[3].x, 0, c2Positions[3].z, 1.3, 0, true, true)\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 0 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[2].x, 0, c2Positions[2].z, 1.3, 0, true, true)\n        TensorCore.getStaticFlatDrawer(GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 255 / 255, 0.3), 1):addTimedCircle(drawTime, c2Positions[1].x, 0, c2Positions[1].z, 1.3, 0, true, true)\n    end\nend\n\nlocal map  = { [416] = 1, [419] = 2, [417] = 3, [418] = 4 }\nlocal map2 = { [416] = 4, [419] = 3, [417] = 2, [418] = 1, }\nlocal myPos\nif data.p2partysynergygroup == \"left\" then\n    myPos = g1Positions[map[data.p2myPSmarker]];\nend\nif data.p2partysynergygroup == \"right\" then\n    if midglitch then\n        myPos = g2Positions[map[data.p2myPSmarker]];\n    else\n        myPos = g2Positions[map2[data.p2myPSmarker]];\n    end\nend\ntop_direct(myPos.x, myPos.z, drawTime)\nd(\"[MuAI TOP] P2分散指路: marker=\"..tostring(marker)..\", group=\"..data.p2partysynergygroup..\", glitch=\"..(midglitch and \"near\" or \"far\")..\", x=\"..tostring(myPos.x)..\", z=\"..tostring(myPos.z)..\", duration=\"..tostring(drawTime)..\", eye=\"..tostring(eye.id)..\", eyeX=\"..tostring(eyePos.x)..\", eyeZ=\"..tostring(eyePos.z))\ndata.MuAiGuideTopQueue_ff032aa9_141fd41f = nil; self.used = true\n",
							conditions = 
							{
								
								{
									"7429e95a-0f20-1a01-8eaa-5bcb7bc26525",
									true,
								},
							},
							gVar = "ACR_TensorMagnum2_CD",
							name = "指路与绘图",
							uuid = "141fd41f-3734-9ab1-aea3-3df3b70ffb07",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							buffCheckType = 5,
							buffIDList = 
							{
								3427,
								3428,
							},
							category = "Self",
							matchAnyBuff = true,
							uuid = "7429e95a-0f20-1a01-8eaa-5bcb7bc26525",
							version = 5,
						},
					},
				},
				mechanicTime = 233.9,
				name = "P2_分散指路",
				timeRange = true,
				timelineIndex = 36,
				timerEndOffset = 20,
				timerStartOffset = 3,
				uuid = "ff032aa9-82a0-b676-8354-0242905bf190",
				version = 2.1,
			},
		},
	},
	[38] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if data.p2stackmarkerid == nil then \n\t\tdata.p2stackmarkerid = {} \nend\ntable.insert(data.p2stackmarkerid,eventArgs.entityID)\nself.used = true",
							conditions = 
							{
								
								{
									"b0aa1537-3fd1-38f8-9429-e7fc34f69eb0",
									true,
								},
							},
							gVar = "ACR_RikuMNK2_CD",
							uuid = "a1089a8c-621a-96e1-9103-08726672654d",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventMarkerID = 100,
							uuid = "b0aa1537-3fd1-38f8-9429-e7fc34f69eb0",
							version = 5,
						},
						inheritedIndex = 1,
					},
				},
				eventType = 4,
				loop = true,
				mechanicTime = 241.3,
				name = "p2_指路采集ID",
				timeRange = true,
				timelineIndex = 38,
				timerEndOffset = 20,
				timerStartOffset = -20,
				uuid = "54e03163-ff1a-8791-b981-b5d37d3d539a",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "e55804c9-a7ee-2811-b315-73c241d84b76",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_cf2284fe_bcf59028\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_cf2284fe_bcf59028 = trState\nend\ntrState.lastTimer = trTime\nlocal top_frame_owner=\"cf2284fe-4e20-ee4f-ae4b-832b951393ee\"\nlocal top_frame_name=\"P2 协同程序 - 男女组合\"\nlocal top_frame_stage=234.3\nlocal top_frame_end=241.4\nlocal top_frame_until=\"p2combo\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    trState.guideStarted=trState.guideStarted or Now()\n    trState.guideStartTimer=trState.guideStartTimer or TensorReactions_CurrentTimer\n    trState.guideName=name\n    trState.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-trState.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if trState.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..trState.guideWait) end\n        data.MuAiGuideTopQueue_cf2284fe_bcf59028 = nil; self.used = true\n        return false\n    end\n    if trState.guidePulse and TimeSince(trState.guidePulse)<150 then return false end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    trState.guidePulse=Now()\n    return true\nend\nlocal function top_wait(reason)\n    if trState.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(trState.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    trState.guideWait=reason\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(trState.guideStartTimer or timer)+trState.guideLifetime/1000)\n    if trState.guideUntil then finish=math.min(finish,trState.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if trState.guideShapes then\n        for _,uuid in ipairs(trState.guideShapes) do Argus.deleteTimedShape(uuid) end\n        trState.guideShapes=nil\n    end\n    local changed=trState.guideKey~=key or not trState.guidePoint or top_dist(p,trState.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=trState.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",trState.guideName,key,p.x,p.z)) end\n    trState.guideKey,trState.guidePoint=key,top_copy(p)\n    trState.guideDrawAt,trState.guideDrawLife=Now(),life\n    trState.guideWait=nil\n    return true\nend\nlocal function top_p2Clones()\n    if not top_begin(\"P2 协同程序男女组合\",7000) then return end\n    local me=MuAiGuide.GetPlayer()\n    if not me then top_wait(\"本人实体未就绪\") return end\n    local function clone(content,model)\n        local found\n        for _,e in pairs(TensorCore.entityList(\"contentid=\"..content) or {}) do\n            if e.pos and Argus.getEntityModel(e)==model and Argus.isEntityVisible(e) then\n                local _,flag=Argus.getEntityTransforms(e.id)\n                if flag==16 or flag==49 then\n                    if found then return end\n                    found={p=top_copy(e.pos),flag=flag}\n                end\n            end\n        end\n        return found\n    end\n    local male,female=clone(7633,15714),clone(7634,15715)\n    if not male or not female then top_wait(\"协同程序男女模型和武器未齐\") return end\n    local mx,mz,fx,fz=male.p.x,male.p.z,female.p.x,female.p.z\n    local sh,ch=sin(female.p.h),cos(female.p.h)\n    local px,pz=me.pos.x,me.pos.z\n    local bestX,bestZ,score,bestR\n    -- Same grid and radial-first tie break, using only scalar snapshots in the solver.\n    for deg=0,355,5 do\n        local angle=deg*pi/180\n        local ux,uz=sin(angle),-cos(angle)\n        for r=1,19,0.5 do\n            local x,z=100+ux*r,100+uz*r\n            local dm=(x-mx)^2+(z-mz)^2\n            local dx,dz=x-fx,z-fz\n            local fw,lr=dx*sh+dz*ch,dx*ch-dz*sh\n            local maleOK=male.flag==16 and dm>10.4^2 or male.flag==49 and dm<9.6^2\n            local femaleOK=female.flag==16 and abs(fw)>5.4 and abs(lr)>5.4 or female.flag==49 and abs(lr)<3.6\n            if maleOK and femaleOK then\n                local d2=(x-px)^2+(z-pz)^2\n                if not score or d2<score or (d2==score and r<bestR) then\n                    bestX,bestZ,score,bestR=x,z,d2,r\n                end\n            end\n        end\n    end\n    local pair={point=bestX and {x=bestX,z=bestZ}}\n    if not pair.point then top_wait(\"协同程序组合未解出安全落点\") return end\n    if top_emit(\"男女组合安全区\",pair.point,trState.guideLifetime) then data.MuAiGuideTopQueue_cf2284fe_bcf59028 = nil; self.used = true end\nend\ntop_p2Clones()\n",
							name = "动态指路",
							uuid = "bcf59028-bc41-6ef3-977d-b89c2f012a48",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 241.3,
				name = "P2 协同程序 - 男女组合",
				timeRange = true,
				timelineIndex = 38,
				timerEndOffset = 0.1,
				timerStartOffset = -7,
				uuid = "cf2284fe-4e20-ee4f-ae4b-832b951393ee",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local timer=TensorReactions_CurrentTimer\nlocal state=data.topGuideP2Sequence\nif not state or timer<state.timer-0.25 then state={timer=timer};data.topGuideP2Sequence=state end\nstate.timer=timer\nlocal id=eventArgs.spellID\nif id==31525 or id==31526 or id==31530 or id==31531 or id==31532 or id==31533 then\n    state.comboAt=Now()\nelseif id==31521 then state.laserAt=Now()\nelseif id==31534 then state.knockbackAt=Now()\nelseif id==31536 then state.stackAt=Now() end\nself.used=true\n",
							conditions = 
							{
								
								{
									"08256ec5-ea27-55c6-a943-94ea2962ce70",
									true,
								},
							},
							name = "保存本次判定",
							uuid = "7e121b63-3de4-6122-8e70-c3e58668699e",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制判定",
							spellIDList = 
							{
								31525,
								31526,
								31530,
								31531,
								31532,
								31533,
								31521,
								31534,
								31536,
							},
							uuid = "08256ec5-ea27-55c6-a943-94ea2962ce70",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 241.3,
				name = "P2 协同程序 - 分段判定接收",
				timeRange = true,
				timelineIndex = 38,
				timerEndOffset = 21,
				timerStartOffset = -7,
				uuid = "e0a815d0-3f62-16ba-9ef4-b5b873a3d1ea",
				version = 2.1,
			},
		},
	},
	[41] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local function ccw(A, B, C)\n    return (C.z - A.z) * (B.x - A.x) > (B.z - A.z) * (C.x - A.x)\nend\nlocal function intersect(A, B, C, D)\n    return ccw(A, C, D) ~= ccw(B, C, D) and ccw(A, B, C) ~= ccw(A, B, D)\nend\nlocal eyePos\nfor _, ent in pairs(TensorCore.entityList(\"contentid=7640\")) do\n    eyePos = ent.pos\n    break\nend\nlocal p = TensorCore.mGetPlayer()\nlocal eyePos2 = { x = 100 - (eyePos.x - 100), y = 0, z = 100 - (eyePos.z - 100) }\nlocal first = TensorCore.mGetEntity(data.p2stackmarkerid[1])\nlocal second = TensorCore.mGetEntity(data.p2stackmarkerid[2])\nif intersect(eyePos, eyePos2, first.pos, second.pos) then\n    --SendTextCommand(\"/e 不换不换！\")\n    data.p2swap = false\nelse\n    data.p2swap = false\n    if TensorCore.getDistance2d(first.pos, eyePos) > TensorCore.getDistance2d(second.pos, eyePos) then\n        local tethers = Argus.getTethersOnEnt(first.id)\n        if (table.valid(tethers)) then\n            for _, tether in pairs(tethers) do\n                if (tether.type == 222) then\n                    local partner = TensorCore.mGetEntity(tether.partnerid)\n                    if (partner ~= nil) then\n                        if p.id == first.id then\n                            SendTextCommand(\"/e 换位！换位！<se.1>\")\n                            data.p2swap = true\n                            self.used = true\n                        end\n                        if partner.id == p.id then\n                            SendTextCommand(\"/e 换位！换位！<se.1>\")\n                            data.p2swap = true\n                            self.used = true\n                        end\n                    end\n                end\n            end\n        end\n    else\n       -- d(\"this person needs to swap: \" .. second.name)\n        local tethers = Argus.getTethersOnEnt(second.id)\n        if (table.valid(tethers)) then\n            for _, tether in pairs(tethers) do\n                if (tether.type == 222) then\n                    local partner = TensorCore.mGetEntity(tether.partnerid)\n                    if (partner ~= nil) then\n                        if p.id == second.id then\n                            SendTextCommand(\"/e 换位！换位！<se.1>\")\n                            data.p2swap = true\n                            self.used = true\n                        end\n                        if partner.id == p.id then\n                            SendTextCommand(\"/e 换位！换位！<se.1>\")\n                            data.p2swap = true\n                            self.used = true\n                        end\n                    end\n                end\n            end\n        end\n    end\nend\nself.used = true",
							conditions = 
							{
								
								{
									"d8cc511e-c7c6-2b41-9141-e3c05b780f5c",
									true,
								},
							},
							gVar = "ACR_RikuMNK2_CD",
							uuid = "894e0a3d-0c51-0c00-9e85-a8c2813b69d5",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return data.p2stackmarkerid ~= nil and table.size(data.p2stackmarkerid) == 2",
							uuid = "d8cc511e-c7c6-2b41-9141-e3c05b780f5c",
							version = 5,
						},
					},
				},
				mechanicTime = 248,
				name = "P2_换位提示",
				timelineIndex = 41,
				timerOffset = -2,
				uuid = "8d2719c4-f3cf-e6ce-91e3-54b828785365",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local top_frame_owner=\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\"\nlocal top_frame_name=\"P2_击退指路\"\nlocal top_frame_stage=250\nlocal top_frame_end=1000000000\nlocal top_frame_after=\"p2laser\"\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal drawTime = 5000\nlocal points = {}\nlocal middleMPos\nfor _, ent in pairs(TensorCore.entityList(\"contentid=7633\")) do\n    if Argus.isEntityVisible(ent) then\n        table.insert(points,\n            {\n                x = ent.pos.x,\n                y = ent.pos.y,\n                z = ent.pos.z,\n                dx = ent.pos.x - 100,\n                dz = ent.pos.z - 100,\n                magnitude = math.sqrt((ent.pos.x - 100) ^ 2 + (ent.pos.z - 100) ^ 2)\n            })\n    end\nend\n\n-- 定义CalculateAngle函数\nfunction CalculateAngle(_point)\n    local _angle = math.atan2(_point.dz, _point.dx)\n    if _angle < 0 then\n        _angle = _angle + 2 * math.pi\n    end\n    return _angle\nend\n\n-- 对points列表进行排序\ntable.sort(points, function(a, b)\n    return CalculateAngle(a) < CalculateAngle(b)\nend)\n\n-- 遍历points列表，计算夹角并输出满足条件的点\nfor i = 1, #points do\n    local index = i\n    local index0 = i - 1 < 1 and #points or i - 1\n    local index1 = i + 1 > #points and 1 or i + 1\n    local cos0 = (points[index].dx * points[index0].dx + points[index].dz * points[index0].dz)\n        / (points[index].magnitude * points[index0].magnitude)\n    local cos1 = (points[index].dx * points[index1].dx + points[index].dz * points[index1].dz)\n        / (points[index].magnitude * points[index1].magnitude)\n    if cos0 > 0.1 and cos1 > 0.1 then\n        middleMPos = points[i]\n    end\nend\n\nlocal midglitch = TensorCore.hasBuff(TensorCore.mGetPlayer(), 3427)\nlocal center2MH = TensorCore.getHeadingToTarget({ x = 100, y = 0, z = 100 }, middleMPos)\n\nlocal heading\nif data.p2partysynergygroup == \"left\" then     -- 左\n    if midglitch then                          -- 如果为近线\n        if data.p2swap then                    --需要交换\n            heading = center2MH - math.pi;     -- 换到下面\n        else\n            heading = center2MH + math.pi / 2; -- 不换 到左边\n        end\n    else\n        if data.p2swap then                    --需要交换\n            heading = center2MH - math.pi / 2; --换到右边\n        else\n            heading = center2MH + math.pi / 2; --不换 到左边\n        end\n    end\nelseif data.p2partysynergygroup == \"right\" then -- 右\n    if midglitch then                           -- 如果为近线\n        if data.p2swap then                     --需要交换\n            heading = center2MH + math.pi / 2;  -- 换到左边\n        else\n            heading = center2MH - math.pi;      -- 不换到下面\n        end\n    else\n        if data.p2swap then                    --需要交换\n            heading = center2MH + math.pi / 2; --换到左边\n        else\n            heading = center2MH - math.pi / 2; --不换 到右边\n        end\n    end\nend\n\nif heading ~= nil then\n    local pos = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, heading, 3)\n    top_direct(pos.x, pos.z, drawTime)\n    local endPos\n    if midglitch then\n        endPos = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, heading, 15)\n    else\n        endPos = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, heading, 19)\n    end\n    top_direct(endPos.x, endPos.z, drawTime, 0.5, 4000)\nelse\n    d('没能计算出heading,不能画图')\nend\nself.used = true\n",
							gVar = "ACR_RikuMNK2_CD",
							uuid = "6bfdb1d2-6de9-4911-b2db-4c5a3d50a1f2",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				mechanicTime = 248,
				name = "P2_击退指路",
				timelineIndex = 41,
				timerOffset = 2,
				uuid = "7de411c0-7b2b-b72b-bcd6-8451ee4dbd34",
				version = 2.1,
			},
			inheritedIndex = 2,
		},
	},
	[48] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "3fc94e77-4268-4f35-8324-9ce786decc7a",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local top_frame_owner=\"a303c16f-a952-dcf5-ba79-3f1e137a25e6\"\nlocal top_frame_name=\"P2 无尽协作 - 接线盾击核爆\"\nlocal top_frame_stage=287.79999999999995\nlocal top_frame_end=316.4\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<287.8 or timer>316.4 then return end\nlocal state=data.topLimitlessGuide\nif not state or timer<state.timer-0.25 then\n    state={timer=timer}\n    data.topLimitlessGuide=state\nend\nif state.finished or (state.guidePulse and TimeSince(state.guidePulse)<150) then return end\nstate.timer=timer\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    state.guideStarted=state.guideStarted or Now()\n    state.guideStartTimer=state.guideStartTimer or TensorReactions_CurrentTimer\n    state.guideName=name\n    state.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-state.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if state.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..state.guideWait) end\n        state.finished=true\n        return false\n    end\n    if state.guidePulse and TimeSince(state.guidePulse)<150 then return false end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    state.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if state.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(state.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    state.guideWait=reason\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(state.guideStartTimer or timer)+state.guideLifetime/1000)\n    if state.guideUntil then finish=math.min(finish,state.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if state.guideShapes then\n        for _,uuid in ipairs(state.guideShapes) do Argus.deleteTimedShape(uuid) end\n        state.guideShapes=nil\n    end\n    local changed=state.guideKey~=key or not state.guidePoint or top_dist(p,state.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=state.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",state.guideName,key,p.x,p.z)) end\n    state.guideKey,state.guidePoint=key,top_copy(p)\n    state.guideDrawAt,state.guideDrawLife=Now(),life\n    state.guideWait=nil\n    return true\nend\nlocal function top_angle(p, c)\n    c = c or {x=100,z=100}\n    return math.atan2(p.x-c.x,c.z-p.z) % (2*pi)\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\n\nlocal function top_limitless()\n    if not top_begin(\"P2 无尽协作\",32500) then return end\n    local me=MuAiGuide.GetPlayer()\n    local party=MuAiGuide.Party\n    if not me or not party then top_wait(\"本人或坦克职责暂不可用\");return end\n    local mt,st=party.MT and party.MT.id,party.ST and party.ST.id\n    local side\n    if me.id==mt then side=-1 elseif me.id==st then side=1 end\n    if not side then\n        if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n        return\n    end\n    if not mt or not st or mt==st then top_wait(\"双T职责尚未确认\");return end\n    -- No non-tank flare assignment, center line, or dependency on flare markers.\n    local inputs=data.topGuideLimitless\n    local blades=top_casts({[31540]=true,[31541]=true})\n    local defense=top_casts({[31527]=true})\n    if #blades>0 or timer<296.1 or #defense~=1 or (inputs and inputs.defenseHit) then\n        if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n        return\n    end\n    local shield=defense[1].pos\n    local a=top_angle(shield)+pi\n    -- Preserve the existing tank bait geometry: two nearest targets, >10 apart.\n    top_emit(\"盾击引导\",top_point(a+side*pi/6,12,shield),1200)\nend\ntop_limitless()\n",
				executeType = 2,
				mechanicTime = 282.4,
				name = "P2 无尽协作 - 接线盾击核爆",
				timeRange = true,
				timelineIndex = 48,
				timerEndOffset = 34,
				timerStartOffset = 5.4,
				uuid = "a303c16f-a952-dcf5-ba79-3f1e137a25e6",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideLimitless={flares={},started=Now()}\nself.used=true\n",
							name = "动态指路",
							uuid = "09de6fbc-5464-15f3-a27b-7d4a3d4a47b4",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 282.4,
				name = "P2 无尽协作 - 输入初始化",
				timeRange = true,
				timelineIndex = 48,
				timerEndOffset = -1,
				timerStartOffset = -5,
				uuid = "b2d008d8-3070-6b4d-9006-7ff88a2feeb9",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_7cdfe28a_988844be\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_7cdfe28a_988844be = trState\nend\ntrState.lastTimer = trTime\nlocal top_frame_owner=\"7cdfe28a-580d-1fa0-be40-5a0e1e9af751\"\nlocal top_frame_name=\"P2 无尽协作 - A侧贴圈集合\"\nlocal top_frame_stage=283.4\nlocal top_frame_end=285.5\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    trState.guideStarted=trState.guideStarted or Now()\n    trState.guideStartTimer=trState.guideStartTimer or TensorReactions_CurrentTimer\n    trState.guideName=name\n    trState.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-trState.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if trState.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..trState.guideWait) end\n        data.MuAiGuideTopQueue_7cdfe28a_988844be = nil; self.used = true\n        return false\n    end\n    if trState.guidePulse and TimeSince(trState.guidePulse)<150 then return false end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    trState.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if trState.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(trState.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    trState.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(trState.guideStartTimer or timer)+trState.guideLifetime/1000)\n    if trState.guideUntil then finish=math.min(finish,trState.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if trState.guideShapes then\n        for _,uuid in ipairs(trState.guideShapes) do Argus.deleteTimedShape(uuid) end\n        trState.guideShapes=nil\n    end\n    local changed=trState.guideKey~=key or not trState.guidePoint or top_dist(p,trState.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=trState.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",trState.guideName,key,p.x,p.z)) end\n    trState.guideKey,trState.guidePoint=key,top_copy(p)\n    trState.guideDrawAt,trState.guideDrawLife=Now(),life\n    trState.guideWait=nil\n    return true\nend\nlocal function top_limitlessGather()\n    if not top_begin(\"P2 无尽协作预集合\",4200) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    if mine==2 or mine==3 then data.MuAiGuideTopQueue_7cdfe28a_988844be = nil; self.used = true return end\n    if top_emit(\"A侧贴目标圈外\",{x=100,z=93.5},4200) then data.MuAiGuideTopQueue_7cdfe28a_988844be = nil; self.used = true end\nend\ntop_limitlessGather()\n",
							name = "动态指路",
							uuid = "988844be-b5b9-785c-8317-ac32b785d57b",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 282.4,
				name = "P2 无尽协作 - A侧贴圈集合",
				timeRange = true,
				timelineIndex = 48,
				timerEndOffset = 3.1,
				timerStartOffset = 1,
				uuid = "7cdfe28a-580d-1fa0-be40-5a0e1e9af751",
				version = 2.1,
			},
		},
	},
	[54] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "4908a600-4460-2563-a300-2ac49109e8e4",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideLimitless\nif s then\n    if eventArgs.spellID==31528 then\n        s.defenseHit=s.defenseHit or {}\n        s.defenseAt=s.defenseAt or Now()\n        for _,id in ipairs(eventArgs.hitTargets or {}) do s.defenseHit[id]=true end\n        if eventArgs.targetID and eventArgs.targetID>0 then s.defenseHit[eventArgs.targetID]=true end\n    elseif eventArgs.spellID==31529 then s.pileDone=true\n    elseif eventArgs.spellID==31538 then s.flaresDone=true end\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"279fe2a1-0b08-9a13-9aa0-4533cd2bd306",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "914d2e87-5445-7e16-a91a-daf601f56085",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31528,
								31529,
								31538,
							},
							uuid = "279fe2a1-0b08-9a13-9aa0-4533cd2bd306",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 306.7,
				name = "P2 无尽协作 - 盾击命中接收",
				timeRange = true,
				timelineIndex = 54,
				timerEndOffset = 12,
				timerStartOffset = -5,
				uuid = "d1b5bc6c-c12e-d377-b7fb-dc0e34a7a633",
				version = 2.1,
			},
		},
	},
	[55] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "4dde82d4-446e-3bdd-92a9-46f37370e6a3",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideLimitless\nif s and not s.flares[eventArgs.entityID] then\n    s.flares[eventArgs.entityID]=true\n    local n=0;for _ in pairs(s.flares) do n=n+1 end\n    d(\"[MuAI TOP] P2无尽协作核爆接收: \"..n..\"/3\")\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"9dd1575f-a799-fdc8-9bea-9e4be60fd255",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "b11d4a9f-6823-7c31-b19f-9c5c3136feba",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgType = 3,
							markerIDList = 
							{
								346,
							},
							name = "机制标记",
							uuid = "9dd1575f-a799-fdc8-9bea-9e4be60fd255",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 4,
				loop = true,
				mechanicTime = 309.7,
				name = "P2 无尽协作 - 三核爆接收",
				timeRange = true,
				timelineIndex = 55,
				timerEndOffset = 1,
				timerStartOffset = -13,
				uuid = "4ba4021b-9651-f0a2-a329-6dfdeb05e04f",
				version = 2.1,
			},
		},
	},
	[62] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "4f96907f-1f7d-1cce-b4f6-1453ddbf8d4a",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local owner=\"4e4fd22d-fc19-103e-8568-2dac2d302271\"\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" then return end\nlocal s=data.topGuideTransition\nif not s or s.version~=2 then\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    return\nend\nif s.pulse and TimeSince(s.pulse)<150 then return end\ns.pulse=Now()\nlocal function clear(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if reason and s.waitReason~=reason then d(\"[MuAI TOP] P2.5 小运动会 等待: \"..reason) end\n    s.waitReason=reason\nend\nif timer<409.3 or timer>=431.4 then clear();self.used=true;return end\nlocal function ready(at) return at and TimeSince(at)>=150 end\nlocal r1,r2=s.rounds[1],s.rounds[2]\nif ready(r2.armAt) then clear();self.used=true;return end\nlocal names={\"MT\",\"ST\",\"H1\",\"H2\",\"D1\",\"D2\",\"D3\",\"D4\"}\nlocal me=MuAiGuide.GetPlayer()\nlocal party=MuAiGuide.Party\nif not me or not me.pos or not party then clear(\"本人或职责暂不可用\");return end\ns.guide=s.guide or {}\nlocal t=s.guide\nif not t.assignment then\n    local spread,stack,plain,seen={},{},{},{}\n    for _,name in ipairs(names) do\n        local id=party[name] and party[name].id\n        if type(id)~=\"number\" or id<=0 or seen[id] then clear(\"八人职责未齐\");return end\n        seen[id]=true\n        local e=TensorCore.mGetEntity(id)\n        if not e then clear(\"队员实体暂不可用\");return end\n        local a,b=TensorCore.hasBuff(e,3425),TensorCore.hasBuff(e,3426)\n        if a and b then clear(\"分散分摊状态冲突\");return end\n        local list=a and spread or (b and stack or plain)\n        list[#list+1]=id\n    end\n    if #spread~=4 or #stack~=2 or #plain~=2 then clear(\"等待分散4人、分摊2人完整状态\");return end\n    t.assignment={}\n    for i,id in ipairs(spread) do t.assignment[id]=i end\n    for i,id in ipairs(stack) do t.assignment[id]=i+4 end\n    for i,id in ipairs(plain) do t.assignment[id]=i+4 end\nend\nlocal mine=t.assignment[me.id]\nif not mine then clear(\"本人不在本轮职责中\");return end\nlocal function dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function point(deg,r)\n    local a=deg*math.pi/180\n    return {x=100+math.sin(a)*r,z=100-math.cos(a)*r}\nend\n-- Read a complete current collection. Never accumulate the three simultaneous casts.\nif not t.arms1 or not t.arms2 then\n    local arms,ids={},{}\n    for _,cid in ipairs({7637,7638}) do\n        for _,e in pairs(TensorCore.entityList(\"contentid=\"..cid) or {}) do\n            if e.pos and not ids[e.id] then\n                local r=dist(e.pos,{x=100,z=100})\n                if r>=12^2 and r<=16^2 then\n                    ids[e.id]=true;arms[#arms+1]={id=e.id,x=e.pos.x,z=e.pos.z}\n                end\n            end\n        end\n    end\n    table.sort(arms,function(a,b)return a.id<b.id end)\n    if not t.arms1 and #arms==3 then t.arms1=arms end\n    if not t.arms1 and #arms==6 then\n        -- Late entry can still identify the first set from its actual three casts.\n        local active={}\n        for _,a in pairs(Argus.getCurrentAOEs() or {}) do\n            if a.aoeID==31566 and a.startTime and a.duration and TimeSince(a.startTime)<a.duration*1000 then\n                active[a.entityID]=true\n            end\n        end\n        local first={}\n        for _,a in ipairs(arms) do if active[a.id] then first[#first+1]=a end end\n        if #first==3 and not r1.armAt then t.arms1=first end\n    end\n    if t.arms1 and #arms==6 then\n        local first,second={},{}\n        for _,a in ipairs(t.arms1) do first[a.id]=true end\n        for _,a in ipairs(arms) do if not first[a.id] then second[#second+1]=a end end\n        if #second==3 then t.arms2=second end\n    end\nend\nlocal radius,label=19,\"第一轮外侧预站位\"\nif ready(r2.thirdAt) and ready(r1.armAt) then\n    radius,label=17,\"第二轮第三圈判定后进环\"\nelseif ready(r1.outerAt) then\n    radius,label=19,\"第一轮第四圈判定后退出\"\nelseif ready(r1.thirdAt) then\n    radius,label=17,\"第一轮第三圈判定后进环\"\nend\nlocal armRound=ready(r1.armAt) and 2 or 1\nlocal fists=armRound==1 and t.arms1 or t.arms2\nif not fists and timer>=424.0 then clear(\"本轮三只拳头实体未齐\");return end\nlocal cacheKey=radius..\":\"..armRound..\":\"..(fists and \"known\" or \"pending\")\nif t.cacheKey~=cacheKey then\n    -- These four six-group layouts were solved and checked offline. Runtime only matches the real arms.\n    local spots={\n        [0]={\n            [17]={{x=83.504973,z=95.887328},{x=95.314165,z=116.341449},{x=104.685835,z=116.341449},{x=116.495027,z=95.887328},{x=88.190808,z=87.771223},{x=111.809192,z=87.771223}},\n            [19]={{x=81.184907,z=97.355711},{x=92.882475,z=117.616493},{x=107.117525,z=117.616493},{x=118.815093,z=97.355711},{x=88.302432,z=85.027796},{x=111.697568,z=85.027796}},\n        },\n        [60]={\n            [17]={{x=83.504973,z=104.112672},{x=87.979185,z=112.020815},{x=112.020815,z=112.020815},{x=116.495027,z=104.112672},{x=95.314165,z=83.658551},{x=104.685835,z=83.658551}},\n            [19]={{x=81.184907,z=102.644289},{x=86.564971,z=113.435029},{x=113.435029,z=113.435029},{x=118.815093,z=102.644289},{x=92.882475,z=82.383507},{x=107.117525,z=82.383507}},\n        },\n    }\n    local pattern\n    if fists then\n        for _,rotation in ipairs({0,60}) do\n            local matches=true\n            for _,f in ipairs(fists) do\n                local nearest=math.huge\n                for index=0,2 do nearest=math.min(nearest,dist(f,point(rotation+index*120,14))) end\n                if nearest>0.2^2 then matches=false;break end\n            end\n            if matches then pattern=rotation;break end\n        end\n        if not pattern then clear(\"拳头实体不符合本机制已核验布局\");return end\n    end\n    if pattern then\n        t.points=spots[pattern][radius]\n    else\n        t.points={}\n        for i,a in ipairs({270,225,135,90,330,30}) do t.points[i]=point(a,radius) end\n    end\n    t.cacheKey=cacheKey\nend\nlocal goal=t.points[mine]\n-- Before the third ring resolves, a long chord between outer points crosses that ring.\n-- Advance around the outside with one current target until the assigned endpoint is reachable.\nif radius==19 then\n    local dx,dz=me.pos.x-100,me.pos.z-100\n    local rr=math.sqrt(dx*dx+dz*dz)\n    if rr>=18.5 then\n        local a=math.atan2(dx,-dz)\n        local b=math.atan2(goal.x-100,100-goal.z)\n        local delta=(b-a+math.pi)%(2*math.pi)-math.pi\n        if math.abs(delta)>18*math.pi/180 then\n            goal=point((a+(delta>0 and 1 or -1)*18*math.pi/180)*180/math.pi,19)\n            label=label..\" - 沿外侧到位\"\n        end\n    end\nend\ndata.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\ndata.topMuAiFrameGuides[owner]={owner=owner,name=\"P2.5 小运动会 - 分散分摊\",key=label,\n    point={x=goal.x,z=goal.z},startTime=timer,endTime=431.4,stage=409.3,issued=timer}\nif s.lastLabel~=label or s.lastCache~=cacheKey then\n    d(string.format(\"[MuAI TOP] P2.5 %s -> %.3f,%.3f\",label,goal.x,goal.z))\n    s.lastLabel,s.lastCache=label,cacheKey\nend\ns.waitReason=nil\n",
				executeType = 2,
				mechanicTime = 414.3,
				name = "P2.5 小运动会 - 分散分摊",
				timeRange = true,
				timelineIndex = 62,
				timerEndOffset = 17.1,
				timerStartOffset = -5,
				uuid = "4e4fd22d-fc19-103e-8568-2dac2d302271",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideTransition={version=2,rounds={{},{}}}\nself.used=true\n",
							name = "动态指路",
							uuid = "7ae4a9ea-9b49-b237-a335-cf3c506e6af6",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 414.3,
				name = "P2.5 小运动会 - 波次初始化",
				timeRange = true,
				timelineIndex = 62,
				timerEndOffset = -4,
				timerStartOffset = -7,
				uuid = "13aa6562-4574-ca8c-a3f5-d1132a7b4f6f",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideTransition\nlocal timer=TensorReactions_CurrentTimer\nif s and s.version==2 and type(timer)==\"number\" then\n    local id=eventArgs.spellID\n    local round\n    if id==31569 or id==31570 then\n        -- Separate unique timeline nodes: 418.4/420.4 and 426.6/428.7.\n        round=timer<422.4 and 1 or 2\n        local r=s.rounds[round]\n        local key=id==31569 and \"thirdAt\" or \"outerAt\"\n        if not r[key] then\n            r[key]=Now()\n            d(\"[MuAI TOP] P2.5 实际判定: 第\"..round..\"轮\"..(id==31569 and \"第三圈\" or \"第四圈\"))\n        end\n    elseif id==31566 then\n        -- The three same-batch hits only establish one round receipt; no hit aggregation.\n        round=timer<427.65 and 1 or 2\n        local r=s.rounds[round]\n        if not r.armAt then\n            r.armAt=Now()\n            d(\"[MuAI TOP] P2.5 实际判定: 第\"..round..\"轮拳头\")\n        end\n    end\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"71fc200c-ddc0-f8e0-9a41-d7e30828ed72",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "de4cff48-99be-fa9f-87ec-2b38a71506b7",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31569,
								31570,
								31566,
							},
							uuid = "71fc200c-ddc0-f8e0-9a41-d7e30828ed72",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 414.3,
				name = "P2.5 小运动会 - 扩散波次接收",
				timeRange = true,
				timelineIndex = 62,
				timerEndOffset = 17,
				timerStartOffset = -2,
				uuid = "ad3a8230-cbc7-8bbf-ba94-393b37fd3d17",
				version = 2.1,
			},
		},
	},
	[76] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "e71c0bb1-ceed-0bb1-ac22-cb0e6c055092",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" then return end\nlocal h=data.topGuideHW\nif not h or h.version~=3 or (h.capturedAt and timer<h.capturedAt-0.25) then\n    h={version=3,rounds={},hits={}};data.topGuideHW=h\nend\nif h.initial then return end\nlocal now=Now()\nif h.capturePulse and now>=h.capturePulse and now-h.capturePulse<150 then return end\nh.capturePulse=now\nlocal names={\"H1\",\"MT\",\"ST\",\"D1\",\"D2\",\"D3\",\"D4\",\"H2\"}\nlocal party=MuAiGuide.Party\nlocal initial,ids,seen,counts={},{},{},{0,0,0,0}\nlocal color,reason\nfor i,name in ipairs(names) do\n    local id=party and party[name] and party[name].id\n    local e=id and TensorCore.mGetEntity(id)\n    if not e or not e.pos or seen[id] then reason=\"MuAi八人职责未齐\";break end\n    ids[i],seen[id]=id,true\n    local role\n    if TensorCore.hasBuff(e,3437) or TensorCore.hasBuff(e,3525) then role=0\n    elseif TensorCore.hasBuff(e,3436) or TensorCore.hasBuff(e,3524) then role=2\n    elseif TensorCore.hasBuff(e,3527) then role=3\n    else\n        local far=TensorCore.getBuff(e,3441)\n        local near=TensorCore.getBuff(e,3503)\n        if far and far.duration<30 then role=1\n        elseif near and near.duration<30 then role=3 end\n    end\n    if role==nil then reason=\"Hello World初始状态未齐\";break end\n    initial[i]=role;counts[role+1]=counts[role+1]+1\n    if role==0 then\n        local value\n        if TensorCore.hasBuff(e,3438) or TensorCore.hasBuff(e,3526) then value=31583\n        elseif TensorCore.hasBuff(e,3439) or TensorCore.hasBuff(e,3429) then value=31584 end\n        if not value then reason=\"大圈毒色未到达\";break end\n        if color and color~=value then reason=\"两名大圈毒色不一致\";break end\n        color=value\n    end\nend\nif not reason then\n    for _,n in ipairs(counts) do if n~=2 then reason=\"四种初始职责必须各有两人\";break end end\nend\nif reason then\n    if h.captureWait~=reason then d(\"[MuAI TOP] P3初始职责等待: \"..reason);h.captureWait=reason end\n    return\nend\nh.initial,h.ids,h.defColor,h.capturedAt=initial,ids,color,timer\nh.captureWait=nil\nd(\"[MuAI TOP] P3初始职责就绪, 大圈塔=\"..color)\n",
				executeType = 2,
				mechanicTime = 441.3,
				name = "P3 Hello World - 初始职责",
				timeRange = true,
				timelineIndex = 76,
				timerEndOffset = 12,
				timerStartOffset = -1,
				uuid = "43f0f71a-4daa-b297-88f6-bd168f7235b3",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideHW={version=3,rounds={},hits={}}\ndata.topGuideP3TV=nil\ndata.p3TVheadbind1,data.p3TVheadbind2,data.p3TVheadbind3=nil,nil,nil\nif data.topMuAiFrameGuides then\n    data.topMuAiFrameGuides[\"43f0f71a-4daa-b297-88f6-bd168f7235b3\"]=nil\nend\nself.used=true\n",
							name = "初始化P3机制状态",
							uuid = "fd0b5d44-cc77-5b56-85c2-2c152ecb06ee",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 441.3,
				name = "P3 - 机制初始化",
				timeRange = true,
				timelineIndex = 76,
				timerEndOffset = -2,
				timerStartOffset = -4,
				uuid = "876617d8-5481-08bd-a115-104da8276f20",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local timer=TensorReactions_CurrentTimer\nlocal id=eventArgs.spellID\nif type(timer)~=\"number\" then self.used=true;return end\nif id==31597 or id==31595 or id==31596 then\n    local tv=data.topGuideP3TV\n    if tv and tv.castTimer and timer>=tv.castTimer then\n        tv.hitTimer=timer\n        if data.topMuAiFrameGuides then data.topMuAiFrameGuides[\"top-p3-monitor\"]=nil end\n    end\nelseif id==31583 or id==31584 then\n    local h=data.topGuideHW\n    if h and h.version==3 then\n        local times={464.4,485.4,506.5,527.8}\n        for wave,at in ipairs(times) do\n            if math.abs(timer-at)<5 then\n                local old=h.hits[wave]\n                if not old or old.timer>timer then h.hits[wave]={timer=timer,clock=Now()} end\n                break\n            end\n        end\n    end\nelseif id==31574 or id==31575 then\n    local h=data.topGuideHW\n    local me=MuAiGuide.GetPlayer()\n    if h and h.version==3 and h.initial and h.ids and me then\n        local times={465.4,486.4,507.5,528.8}\n        local wave\n        for i,at in ipairs(times)do if math.abs(timer-at)<4 then wave=i;break end end\n        if wave and wave<4 then\n            local slots={};for i,entID in ipairs(h.ids)do slots[entID]=i end\n            local ownSlot=slots[me.id]\n            local ownRole=ownSlot and (h.initial[ownSlot]+wave-1)%4\n            local wanted=id==31574 and 2 or 0\n            local included,donor=false,nil\n            for _,entID in ipairs(eventArgs.hitTargets or {})do\n                if entID==me.id then included=true end\n                local slot=slots[entID]\n                if slot and (h.initial[slot]+wave-1)%4==wanted then\n                    if donor and donor~=entID then donor=false;break end\n                    donor=entID\n                end\n            end\n            if included and donor and ((id==31574 and ownRole==1) or (id==31575 and ownRole==3)) then\n                h.partnerHits=h.partnerHits or {}\n                h.partnerHits[wave]={receiverID=me.id,donorID=donor,timer=timer}\n                d(\"[MuAI TOP] P3第\"..wave..\"轮实际搭档确认: \"..donor)\n            end\n        end\n    end\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"c213278b-8b34-88bd-a22e-83467062749d",
									true,
								},
							},
							name = "记录实际踩塔与电视判定",
							uuid = "62b5e178-a6dd-8ca5-9ad8-b89f5f046046",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31574,
								31575,
								31583,
								31584,
								31595,
								31596,
								31597,
							},
							uuid = "c213278b-8b34-88bd-a22e-83467062749d",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 441.3,
				name = "P3 - 踩塔与电视判定接收",
				timeRange = true,
				timelineIndex = 76,
				timerEndOffset = 131,
				timerStartOffset = 5,
				uuid = "9cc672d4-111b-aeab-a8cd-f069a347f3b4",
				version = 2.1,
			},
		},
	},
	[78] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "dafdb47d-a5e1-adce-9823-c2bd2ed75c7c",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local wave=1\nlocal stage=453.4\nlocal finish=474.4\nlocal towerAt=465.4\n-- Four copies use their own native Latent Defect timeline node; no round counter.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" then return end\nlocal h=data.topGuideHW\nif not h or h.version~=3 then return end\nlocal rs=h.rounds[wave]\nif not rs or (rs.lastTimer and timer<rs.lastTimer-0.25) then\n    rs={};h.rounds[wave]=rs\n    if h.hits[wave] and h.hits[wave].timer>timer then h.hits[wave]=nil end\nend\nrs.lastTimer=timer\nlocal now=Now()\nlocal resolved=timer>=towerAt\nlocal changed=rs.resolved~=resolved\nrs.resolved=resolved\nif not changed and rs.pulse and now>=rs.pulse and now-rs.pulse<50 then return end\nrs.pulse=now\nlocal owner=\"top-p3-hw-\"..wave\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.wait~=reason then d(\"[MuAI TOP] P3第\"..wave..\"轮等待: \"..reason);rs.wait=reason end\nend\nlocal function emit(key,p)\n    if not p then wait(\"当前落点暂不可用\");return end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[owner]={owner=owner,name=\"P3 Hello World 第\"..wave..\"轮\",key=key,\n        point={x=p.x,z=p.z},startTime=timer,endTime=finish,stage=stage,issued=timer}\n    if rs.key~=key then d(string.format(\"[MuAI TOP] P3第%d轮 %s -> %.3f,%.3f\",wave,key,p.x,p.z));rs.key=key end\n    rs.wait=nil\nend\nlocal function clear(key)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.key~=key then d(\"[MuAI TOP] P3第\"..wave..\"轮 \"..key);rs.key=key end\n    rs.wait=nil\nend\nif not h.initial or not h.ids or not h.defColor then wait(\"初始八人职责未齐\");return end\nlocal party,mine={},nil\nlocal me=MuAiGuide.GetPlayer()\nif not me then wait(\"本人实体暂不可用\");return end\nfor i,id in ipairs(h.ids) do\n    local e=TensorCore.mGetEntity(id)\n    if not e or not e.pos then wait(\"本轮队员实体暂不可用\");return end\n    party[i]=e;if me.id==id then mine=i end\nend\nif not mine then wait(\"本人不在已确认职责中\");return end\nlocal pi,abs,sin,cos=math.pi,math.abs,math.sin,math.cos\nlocal function dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function angle(p) return math.atan2(p.x-100,100-p.z)%(2*pi) end\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function point(a,r) return {x=100+sin(a)*r,z=100-cos(a)*r} end\nlocal role=(h.initial[mine]+wave-1)%4\nif not rs.pre then\n    local towers,seen,first,last={},{},nil,nil\n    for _,a in pairs(Argus.getCurrentAOEs() or {}) do\n        if (a.aoeID==31583 or a.aoeID==31584) and a.x and a.z and a.entityID and a.startTime and a.duration then\n            local age=TimeSince(a.startTime)\n            if age>=-1000 and age<a.duration*1000+200 and not seen[a.entityID] then\n                seen[a.entityID]=true\n                towers[#towers+1]={pos={x=a.x,z=a.z},color=a.aoeID,id=a.entityID}\n                first=first and math.min(first,a.startTime) or a.startTime\n                last=last and math.max(last,a.startTime) or a.startTime\n            end\n        end\n    end\n    if #towers~=4 or last-first>500 then wait(\"同轮四塔快照未齐\");return end\n    table.sort(towers,function(a,b) return angle(a.pos)<angle(b.pos) end)\n    local def,stack,groups={},{},{{},{},{},{}}\n    for _,t in ipairs(towers) do\n        local list=t.color==h.defColor and def or stack;list[#list+1]=t\n    end\n    if #def~=2 or #stack~=2 then wait(\"两种颜色的塔必须各有两座\");return end\n    for i,r in ipairs(h.initial) do local g=groups[(r+wave-1)%4+1];g[#g+1]=i end\n    local pre,assigned={},{}\n    for r=0,3 do\n        local list=(r==0 or (r==3 and wave<4)) and def or stack\n        local group=groups[r+1]\n        local direct=dist(party[group[1]].pos,list[1].pos)+dist(party[group[2]].pos,list[2].pos)\n        local crossed=dist(party[group[1]].pos,list[2].pos)+dist(party[group[2]].pos,list[1].pos)\n        local order=crossed<direct and {2,1} or {1,2}\n        assigned[r+1]=order\n        local mid=angle({x=(list[1].pos.x+list[2].pos.x)/2,z=(list[1].pos.z+list[2].pos.z)/2})\n        for rank,slot in ipairs(group) do\n            local a=angle(list[order[rank]].pos)\n            local side=delta(a,mid)>0 and 1 or -1\n            if r==0 then pre[slot]=point(a,15.5)\n            elseif r==2 then pre[slot]=point(a-side*20*pi/180,12.5)\n            elseif r==1 or (r==3 and wave==4) then pre[slot]=point(a-side*32*pi/180,12.5)\n            else pre[slot]=point(a+side*30*pi/180,15.5) end\n        end\n    end\n    local donors={}\n    for _,r in ipairs({1,3}) do\n        local dr=r==1 and 2 or 0\n        for rank,slot in ipairs(groups[r+1]) do\n            local tower=assigned[r+1][rank]\n            local donorRank=assigned[dr+1][1]==tower and 1 or 2\n            donors[slot]=groups[dr+1][donorRank]\n        end\n    end\n    rs.pre,rs.groups,rs.donors=pre,groups,donors\nend\n-- Bind to the actual donor next to the guided lane when the players have settled.\n-- A full verdict event may confirm this identity; tower assignment is not a person assignment.\nif (role==1 or role==3) and wave<4 and timer>=towerAt-3 and not rs.boundDonorID then\n    local group=rs.groups[role==1 and 3 or 1]\n    local a,b=party[group[1]],party[group[2]]\n    rs.boundDonorID=dist(rs.pre[mine],a.pos)<=dist(rs.pre[mine],b.pos) and a.id or b.id\nend\nlocal confirmed=h.partnerHits and h.partnerHits[wave]\nif confirmed and confirmed.receiverID==me.id then rs.boundDonorID=confirmed.donorID end\nlocal function tether(e,kind)\n    local found\n    for _,t in pairs(Argus.getTethersOnEnt(e.id) or {}) do\n        if t.type==kind then\n            if found and found.partnerid~=t.partnerid then return nil,\"同类连线不唯一\" end\n            found=t\n        end\n    end\n    return found\nend\nlocal near,nearError=tether(party[mine],224)\nlocal far,farError=tether(party[mine],225)\nif nearError or farError then wait(nearError or farError);return end\nif near then rs.nearSeen=true end\nif far then rs.farSeen=true end\nlocal function linePoint(t,isFar)\n    local known=false\n    for _,id in ipairs(h.ids) do if id==t.partnerid and id~=party[mine].id then known=true;break end end\n    if not known then return nil end\n    local partner=TensorCore.mGetEntity(t.partnerid)\n    if not partner or not partner.pos then return nil end\n    local a,b=angle(party[mine].pos),angle(partner.pos)\n    local gap=delta(b,a)\n    if abs(gap)>pi-0.02 then return nil end\n    local mid=a+gap/2\n    if not isFar then return point(mid,12.5) end\n    local offset=delta(a,mid)\n    local side=offset>0 and 1 or -1\n    if abs(offset)<0.01 then side=mine<rs.groups[2][2] and -1 or 1 end\n    return point(mid+side*math.max(abs(offset),pi/6),12.5)\nend\n-- Final local pair each stays in one stack. Their goals approach to 5m, never the middle.\nif wave==4 and role==3 then\n    if resolved then clear(\"末轮分摊判定完成, 撤线\");return end\n    local soakers=rs.groups[3]\n    local a,b=party[soakers[1]],party[soakers[2]]\n    local length=math.sqrt(dist(a.pos,b.pos))\n    local ownGroup=rs.groups[4]\n    if not rs.finalDonorID and timer>=towerAt-4 then\n        local x,y=party[ownGroup[1]].pos,party[ownGroup[2]].pos\n        local direct=dist(x,a.pos)+dist(y,b.pos)\n        local crossed=dist(x,b.pos)+dist(y,a.pos)\n        local first=mine==ownGroup[1]\n        rs.finalDonorID=((crossed<direct)==first) and b.id or a.id\n    end\n    local target=rs.pre[mine]\n    if rs.finalDonorID and length>7.5 and length<=13.5 then\n        if rs.finalDonorID==b.id then a,b=b,a end\n        local ratio=(length-5)/(2*length)\n        local candidate={x=a.pos.x+(b.pos.x-a.pos.x)*ratio,z=a.pos.z+(b.pos.z-a.pos.z)*ratio}\n        -- Stand in one 5m stack with margin, outside the other stack including player radius.\n        if dist(candidate,a.pos)<4.5^2 and dist(candidate,b.pos)>5.75^2 then target=candidate end\n    end\n    emit(\"末轮只进本人一侧分摊并靠近断线\",target);return\nend\nif not resolved then\n    emit(({\"大圈踩塔\",\"环内分摊\",\"分摊踩塔\",\"塔外接大圈\"})[role+1],rs.hold or rs.pre[mine]);return\nend\nif role==0 or role==2 then\n    local red=(role==0 and h.defColor==31583) or (role==2 and h.defColor==31584)\n    local present=TensorCore.hasBuff(party[mine],red and 3526 or 3429)\n    if present then rs.donorRotSeen=true end\n    if (rs.donorRotSeen and not present) or timer>=towerAt+10 then clear(\"本轮传毒判定完成, 撤线\");return end\n    if role==0 then\n        emit(\"大圈判定后进目标圈边\",point(angle(rs.pre[mine]),12.5))\n    else\n        emit(\"分摊判定后原位传毒\",rs.pre[mine])\n    end\n    return\nend\nlocal expected=(role==3 and h.defColor==31583) or (role==1 and h.defColor==31584)\nlocal rot,immune=expected and 3526 or 3429,expected and 3432 or 3433\nif wave==4 or TensorCore.hasBuff(party[mine],rot) or TensorCore.hasBuff(party[mine],immune) then rs.received=true end\nif not rs.received then\n    local donor=rs.boundDonorID and TensorCore.mGetEntity(rs.boundDonorID)\n    if not donor or not TensorCore.hasBuff(donor,rot) then wait(\"对应毒的来源暂不可用\");return end\n    rs.pickup={x=donor.pos.x,z=donor.pos.z}\n    emit(role==3 and \"踩塔后接大圈毒\" or \"踩塔后接分摊毒\",rs.pickup);return\nend\nif (role==1 and rs.farSeen and not far and not TensorCore.hasBuff(party[mine],3530))\n    or (role==3 and rs.nearSeen and not near and not TensorCore.hasBuff(party[mine],3529)) then\n    clear(\"本轮断线完成, 撤线\");return\nend\nif far then\n    rs.farPoint=rs.farPoint or linePoint(far,true)\n    if not rs.farPoint then wait(\"远线搭档位置暂不可用\");return end\n    rs.hold=rs.farPoint\n    emit(\"环内拉开断远线\",rs.farPoint);return\nelseif near then\n    if wave<4 then\n        local pending=false\n        for _,slot in ipairs(rs.groups[2]) do\n            if TensorCore.hasBuff(party[slot],3530) or tether(party[slot],225) then pending=true;break end\n        end\n        if pending then emit(\"接毒后原位等待远线\",rs.pickup or rs.pre[mine]);return end\n    end\n    rs.nearPoint=rs.nearPoint or linePoint(near,false)\n    if not rs.nearPoint then wait(\"近线搭档位置暂不可用\");return end\n    rs.hold=rs.nearPoint\n    emit(\"环内会合断近线\",rs.nearPoint);return\nend\nemit(\"接毒后等待本人的连线\",rs.pickup or rs.pre[mine])\n",
				executeType = 2,
				mechanicTime = 464.4,
				name = "P3 Hello World - 第1轮指路",
				timeRange = true,
				timelineIndex = 78,
				timerEndOffset = 10,
				timerStartOffset = -11,
				uuid = "2f508bf8-33f1-22ed-9c4c-82522d38b256",
				version = 2.1,
			},
		},
	},
	[81] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "3ed7150d-4f76-8807-aaf0-bfe29c71b906",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local wave=2\nlocal stage=474.4\nlocal finish=495.5\nlocal towerAt=486.4\n-- Four copies use their own native Latent Defect timeline node; no round counter.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" then return end\nlocal h=data.topGuideHW\nif not h or h.version~=3 then return end\nlocal rs=h.rounds[wave]\nif not rs or (rs.lastTimer and timer<rs.lastTimer-0.25) then\n    rs={};h.rounds[wave]=rs\n    if h.hits[wave] and h.hits[wave].timer>timer then h.hits[wave]=nil end\nend\nrs.lastTimer=timer\nlocal now=Now()\nlocal resolved=timer>=towerAt\nlocal changed=rs.resolved~=resolved\nrs.resolved=resolved\nif not changed and rs.pulse and now>=rs.pulse and now-rs.pulse<50 then return end\nrs.pulse=now\nlocal owner=\"top-p3-hw-\"..wave\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.wait~=reason then d(\"[MuAI TOP] P3第\"..wave..\"轮等待: \"..reason);rs.wait=reason end\nend\nlocal function emit(key,p)\n    if not p then wait(\"当前落点暂不可用\");return end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[owner]={owner=owner,name=\"P3 Hello World 第\"..wave..\"轮\",key=key,\n        point={x=p.x,z=p.z},startTime=timer,endTime=finish,stage=stage,issued=timer}\n    if rs.key~=key then d(string.format(\"[MuAI TOP] P3第%d轮 %s -> %.3f,%.3f\",wave,key,p.x,p.z));rs.key=key end\n    rs.wait=nil\nend\nlocal function clear(key)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.key~=key then d(\"[MuAI TOP] P3第\"..wave..\"轮 \"..key);rs.key=key end\n    rs.wait=nil\nend\nif not h.initial or not h.ids or not h.defColor then wait(\"初始八人职责未齐\");return end\nlocal party,mine={},nil\nlocal me=MuAiGuide.GetPlayer()\nif not me then wait(\"本人实体暂不可用\");return end\nfor i,id in ipairs(h.ids) do\n    local e=TensorCore.mGetEntity(id)\n    if not e or not e.pos then wait(\"本轮队员实体暂不可用\");return end\n    party[i]=e;if me.id==id then mine=i end\nend\nif not mine then wait(\"本人不在已确认职责中\");return end\nlocal pi,abs,sin,cos=math.pi,math.abs,math.sin,math.cos\nlocal function dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function angle(p) return math.atan2(p.x-100,100-p.z)%(2*pi) end\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function point(a,r) return {x=100+sin(a)*r,z=100-cos(a)*r} end\nlocal role=(h.initial[mine]+wave-1)%4\nif not rs.pre then\n    local towers,seen,first,last={},{},nil,nil\n    for _,a in pairs(Argus.getCurrentAOEs() or {}) do\n        if (a.aoeID==31583 or a.aoeID==31584) and a.x and a.z and a.entityID and a.startTime and a.duration then\n            local age=TimeSince(a.startTime)\n            if age>=-1000 and age<a.duration*1000+200 and not seen[a.entityID] then\n                seen[a.entityID]=true\n                towers[#towers+1]={pos={x=a.x,z=a.z},color=a.aoeID,id=a.entityID}\n                first=first and math.min(first,a.startTime) or a.startTime\n                last=last and math.max(last,a.startTime) or a.startTime\n            end\n        end\n    end\n    if #towers~=4 or last-first>500 then wait(\"同轮四塔快照未齐\");return end\n    table.sort(towers,function(a,b) return angle(a.pos)<angle(b.pos) end)\n    local def,stack,groups={},{},{{},{},{},{}}\n    for _,t in ipairs(towers) do\n        local list=t.color==h.defColor and def or stack;list[#list+1]=t\n    end\n    if #def~=2 or #stack~=2 then wait(\"两种颜色的塔必须各有两座\");return end\n    for i,r in ipairs(h.initial) do local g=groups[(r+wave-1)%4+1];g[#g+1]=i end\n    local pre,assigned={},{}\n    for r=0,3 do\n        local list=(r==0 or (r==3 and wave<4)) and def or stack\n        local group=groups[r+1]\n        local direct=dist(party[group[1]].pos,list[1].pos)+dist(party[group[2]].pos,list[2].pos)\n        local crossed=dist(party[group[1]].pos,list[2].pos)+dist(party[group[2]].pos,list[1].pos)\n        local order=crossed<direct and {2,1} or {1,2}\n        assigned[r+1]=order\n        local mid=angle({x=(list[1].pos.x+list[2].pos.x)/2,z=(list[1].pos.z+list[2].pos.z)/2})\n        for rank,slot in ipairs(group) do\n            local a=angle(list[order[rank]].pos)\n            local side=delta(a,mid)>0 and 1 or -1\n            if r==0 then pre[slot]=point(a,15.5)\n            elseif r==2 then pre[slot]=point(a-side*20*pi/180,12.5)\n            elseif r==1 or (r==3 and wave==4) then pre[slot]=point(a-side*32*pi/180,12.5)\n            else pre[slot]=point(a+side*30*pi/180,15.5) end\n        end\n    end\n    local donors={}\n    for _,r in ipairs({1,3}) do\n        local dr=r==1 and 2 or 0\n        for rank,slot in ipairs(groups[r+1]) do\n            local tower=assigned[r+1][rank]\n            local donorRank=assigned[dr+1][1]==tower and 1 or 2\n            donors[slot]=groups[dr+1][donorRank]\n        end\n    end\n    rs.pre,rs.groups,rs.donors=pre,groups,donors\nend\n-- Bind to the actual donor next to the guided lane when the players have settled.\n-- A full verdict event may confirm this identity; tower assignment is not a person assignment.\nif (role==1 or role==3) and wave<4 and timer>=towerAt-3 and not rs.boundDonorID then\n    local group=rs.groups[role==1 and 3 or 1]\n    local a,b=party[group[1]],party[group[2]]\n    rs.boundDonorID=dist(rs.pre[mine],a.pos)<=dist(rs.pre[mine],b.pos) and a.id or b.id\nend\nlocal confirmed=h.partnerHits and h.partnerHits[wave]\nif confirmed and confirmed.receiverID==me.id then rs.boundDonorID=confirmed.donorID end\nlocal function tether(e,kind)\n    local found\n    for _,t in pairs(Argus.getTethersOnEnt(e.id) or {}) do\n        if t.type==kind then\n            if found and found.partnerid~=t.partnerid then return nil,\"同类连线不唯一\" end\n            found=t\n        end\n    end\n    return found\nend\nlocal near,nearError=tether(party[mine],224)\nlocal far,farError=tether(party[mine],225)\nif nearError or farError then wait(nearError or farError);return end\nif near then rs.nearSeen=true end\nif far then rs.farSeen=true end\nlocal function linePoint(t,isFar)\n    local known=false\n    for _,id in ipairs(h.ids) do if id==t.partnerid and id~=party[mine].id then known=true;break end end\n    if not known then return nil end\n    local partner=TensorCore.mGetEntity(t.partnerid)\n    if not partner or not partner.pos then return nil end\n    local a,b=angle(party[mine].pos),angle(partner.pos)\n    local gap=delta(b,a)\n    if abs(gap)>pi-0.02 then return nil end\n    local mid=a+gap/2\n    if not isFar then return point(mid,12.5) end\n    local offset=delta(a,mid)\n    local side=offset>0 and 1 or -1\n    if abs(offset)<0.01 then side=mine<rs.groups[2][2] and -1 or 1 end\n    return point(mid+side*math.max(abs(offset),pi/6),12.5)\nend\n-- Final local pair each stays in one stack. Their goals approach to 5m, never the middle.\nif wave==4 and role==3 then\n    if resolved then clear(\"末轮分摊判定完成, 撤线\");return end\n    local soakers=rs.groups[3]\n    local a,b=party[soakers[1]],party[soakers[2]]\n    local length=math.sqrt(dist(a.pos,b.pos))\n    local ownGroup=rs.groups[4]\n    if not rs.finalDonorID and timer>=towerAt-4 then\n        local x,y=party[ownGroup[1]].pos,party[ownGroup[2]].pos\n        local direct=dist(x,a.pos)+dist(y,b.pos)\n        local crossed=dist(x,b.pos)+dist(y,a.pos)\n        local first=mine==ownGroup[1]\n        rs.finalDonorID=((crossed<direct)==first) and b.id or a.id\n    end\n    local target=rs.pre[mine]\n    if rs.finalDonorID and length>7.5 and length<=13.5 then\n        if rs.finalDonorID==b.id then a,b=b,a end\n        local ratio=(length-5)/(2*length)\n        local candidate={x=a.pos.x+(b.pos.x-a.pos.x)*ratio,z=a.pos.z+(b.pos.z-a.pos.z)*ratio}\n        -- Stand in one 5m stack with margin, outside the other stack including player radius.\n        if dist(candidate,a.pos)<4.5^2 and dist(candidate,b.pos)>5.75^2 then target=candidate end\n    end\n    emit(\"末轮只进本人一侧分摊并靠近断线\",target);return\nend\nif not resolved then\n    emit(({\"大圈踩塔\",\"环内分摊\",\"分摊踩塔\",\"塔外接大圈\"})[role+1],rs.hold or rs.pre[mine]);return\nend\nif role==0 or role==2 then\n    local red=(role==0 and h.defColor==31583) or (role==2 and h.defColor==31584)\n    local present=TensorCore.hasBuff(party[mine],red and 3526 or 3429)\n    if present then rs.donorRotSeen=true end\n    if (rs.donorRotSeen and not present) or timer>=towerAt+10 then clear(\"本轮传毒判定完成, 撤线\");return end\n    if role==0 then\n        emit(\"大圈判定后进目标圈边\",point(angle(rs.pre[mine]),12.5))\n    else\n        emit(\"分摊判定后原位传毒\",rs.pre[mine])\n    end\n    return\nend\nlocal expected=(role==3 and h.defColor==31583) or (role==1 and h.defColor==31584)\nlocal rot,immune=expected and 3526 or 3429,expected and 3432 or 3433\nif wave==4 or TensorCore.hasBuff(party[mine],rot) or TensorCore.hasBuff(party[mine],immune) then rs.received=true end\nif not rs.received then\n    local donor=rs.boundDonorID and TensorCore.mGetEntity(rs.boundDonorID)\n    if not donor or not TensorCore.hasBuff(donor,rot) then wait(\"对应毒的来源暂不可用\");return end\n    rs.pickup={x=donor.pos.x,z=donor.pos.z}\n    emit(role==3 and \"踩塔后接大圈毒\" or \"踩塔后接分摊毒\",rs.pickup);return\nend\nif (role==1 and rs.farSeen and not far and not TensorCore.hasBuff(party[mine],3530))\n    or (role==3 and rs.nearSeen and not near and not TensorCore.hasBuff(party[mine],3529)) then\n    clear(\"本轮断线完成, 撤线\");return\nend\nif far then\n    rs.farPoint=rs.farPoint or linePoint(far,true)\n    if not rs.farPoint then wait(\"远线搭档位置暂不可用\");return end\n    rs.hold=rs.farPoint\n    emit(\"环内拉开断远线\",rs.farPoint);return\nelseif near then\n    if wave<4 then\n        local pending=false\n        for _,slot in ipairs(rs.groups[2]) do\n            if TensorCore.hasBuff(party[slot],3530) or tether(party[slot],225) then pending=true;break end\n        end\n        if pending then emit(\"接毒后原位等待远线\",rs.pickup or rs.pre[mine]);return end\n    end\n    rs.nearPoint=rs.nearPoint or linePoint(near,false)\n    if not rs.nearPoint then wait(\"近线搭档位置暂不可用\");return end\n    rs.hold=rs.nearPoint\n    emit(\"环内会合断近线\",rs.nearPoint);return\nend\nemit(\"接毒后等待本人的连线\",rs.pickup or rs.pre[mine])\n",
				executeType = 2,
				mechanicTime = 485.4,
				name = "P3 Hello World - 第2轮指路",
				timeRange = true,
				timelineIndex = 81,
				timerEndOffset = 10.1,
				timerStartOffset = -11,
				uuid = "e380a3ef-19e0-9ef3-a630-4034402859a5",
				version = 2.1,
			},
		},
	},
	[84] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "7b22130e-3318-5e41-a682-39653ebeedaa",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local wave=3\nlocal stage=495.5\nlocal finish=516.8\nlocal towerAt=507.5\n-- Four copies use their own native Latent Defect timeline node; no round counter.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" then return end\nlocal h=data.topGuideHW\nif not h or h.version~=3 then return end\nlocal rs=h.rounds[wave]\nif not rs or (rs.lastTimer and timer<rs.lastTimer-0.25) then\n    rs={};h.rounds[wave]=rs\n    if h.hits[wave] and h.hits[wave].timer>timer then h.hits[wave]=nil end\nend\nrs.lastTimer=timer\nlocal now=Now()\nlocal resolved=timer>=towerAt\nlocal changed=rs.resolved~=resolved\nrs.resolved=resolved\nif not changed and rs.pulse and now>=rs.pulse and now-rs.pulse<50 then return end\nrs.pulse=now\nlocal owner=\"top-p3-hw-\"..wave\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.wait~=reason then d(\"[MuAI TOP] P3第\"..wave..\"轮等待: \"..reason);rs.wait=reason end\nend\nlocal function emit(key,p)\n    if not p then wait(\"当前落点暂不可用\");return end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[owner]={owner=owner,name=\"P3 Hello World 第\"..wave..\"轮\",key=key,\n        point={x=p.x,z=p.z},startTime=timer,endTime=finish,stage=stage,issued=timer}\n    if rs.key~=key then d(string.format(\"[MuAI TOP] P3第%d轮 %s -> %.3f,%.3f\",wave,key,p.x,p.z));rs.key=key end\n    rs.wait=nil\nend\nlocal function clear(key)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.key~=key then d(\"[MuAI TOP] P3第\"..wave..\"轮 \"..key);rs.key=key end\n    rs.wait=nil\nend\nif not h.initial or not h.ids or not h.defColor then wait(\"初始八人职责未齐\");return end\nlocal party,mine={},nil\nlocal me=MuAiGuide.GetPlayer()\nif not me then wait(\"本人实体暂不可用\");return end\nfor i,id in ipairs(h.ids) do\n    local e=TensorCore.mGetEntity(id)\n    if not e or not e.pos then wait(\"本轮队员实体暂不可用\");return end\n    party[i]=e;if me.id==id then mine=i end\nend\nif not mine then wait(\"本人不在已确认职责中\");return end\nlocal pi,abs,sin,cos=math.pi,math.abs,math.sin,math.cos\nlocal function dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function angle(p) return math.atan2(p.x-100,100-p.z)%(2*pi) end\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function point(a,r) return {x=100+sin(a)*r,z=100-cos(a)*r} end\nlocal role=(h.initial[mine]+wave-1)%4\nif not rs.pre then\n    local towers,seen,first,last={},{},nil,nil\n    for _,a in pairs(Argus.getCurrentAOEs() or {}) do\n        if (a.aoeID==31583 or a.aoeID==31584) and a.x and a.z and a.entityID and a.startTime and a.duration then\n            local age=TimeSince(a.startTime)\n            if age>=-1000 and age<a.duration*1000+200 and not seen[a.entityID] then\n                seen[a.entityID]=true\n                towers[#towers+1]={pos={x=a.x,z=a.z},color=a.aoeID,id=a.entityID}\n                first=first and math.min(first,a.startTime) or a.startTime\n                last=last and math.max(last,a.startTime) or a.startTime\n            end\n        end\n    end\n    if #towers~=4 or last-first>500 then wait(\"同轮四塔快照未齐\");return end\n    table.sort(towers,function(a,b) return angle(a.pos)<angle(b.pos) end)\n    local def,stack,groups={},{},{{},{},{},{}}\n    for _,t in ipairs(towers) do\n        local list=t.color==h.defColor and def or stack;list[#list+1]=t\n    end\n    if #def~=2 or #stack~=2 then wait(\"两种颜色的塔必须各有两座\");return end\n    for i,r in ipairs(h.initial) do local g=groups[(r+wave-1)%4+1];g[#g+1]=i end\n    local pre,assigned={},{}\n    for r=0,3 do\n        local list=(r==0 or (r==3 and wave<4)) and def or stack\n        local group=groups[r+1]\n        local direct=dist(party[group[1]].pos,list[1].pos)+dist(party[group[2]].pos,list[2].pos)\n        local crossed=dist(party[group[1]].pos,list[2].pos)+dist(party[group[2]].pos,list[1].pos)\n        local order=crossed<direct and {2,1} or {1,2}\n        assigned[r+1]=order\n        local mid=angle({x=(list[1].pos.x+list[2].pos.x)/2,z=(list[1].pos.z+list[2].pos.z)/2})\n        for rank,slot in ipairs(group) do\n            local a=angle(list[order[rank]].pos)\n            local side=delta(a,mid)>0 and 1 or -1\n            if r==0 then pre[slot]=point(a,15.5)\n            elseif r==2 then pre[slot]=point(a-side*20*pi/180,12.5)\n            elseif r==1 or (r==3 and wave==4) then pre[slot]=point(a-side*32*pi/180,12.5)\n            else pre[slot]=point(a+side*30*pi/180,15.5) end\n        end\n    end\n    local donors={}\n    for _,r in ipairs({1,3}) do\n        local dr=r==1 and 2 or 0\n        for rank,slot in ipairs(groups[r+1]) do\n            local tower=assigned[r+1][rank]\n            local donorRank=assigned[dr+1][1]==tower and 1 or 2\n            donors[slot]=groups[dr+1][donorRank]\n        end\n    end\n    rs.pre,rs.groups,rs.donors=pre,groups,donors\nend\n-- Bind to the actual donor next to the guided lane when the players have settled.\n-- A full verdict event may confirm this identity; tower assignment is not a person assignment.\nif (role==1 or role==3) and wave<4 and timer>=towerAt-3 and not rs.boundDonorID then\n    local group=rs.groups[role==1 and 3 or 1]\n    local a,b=party[group[1]],party[group[2]]\n    rs.boundDonorID=dist(rs.pre[mine],a.pos)<=dist(rs.pre[mine],b.pos) and a.id or b.id\nend\nlocal confirmed=h.partnerHits and h.partnerHits[wave]\nif confirmed and confirmed.receiverID==me.id then rs.boundDonorID=confirmed.donorID end\nlocal function tether(e,kind)\n    local found\n    for _,t in pairs(Argus.getTethersOnEnt(e.id) or {}) do\n        if t.type==kind then\n            if found and found.partnerid~=t.partnerid then return nil,\"同类连线不唯一\" end\n            found=t\n        end\n    end\n    return found\nend\nlocal near,nearError=tether(party[mine],224)\nlocal far,farError=tether(party[mine],225)\nif nearError or farError then wait(nearError or farError);return end\nif near then rs.nearSeen=true end\nif far then rs.farSeen=true end\nlocal function linePoint(t,isFar)\n    local known=false\n    for _,id in ipairs(h.ids) do if id==t.partnerid and id~=party[mine].id then known=true;break end end\n    if not known then return nil end\n    local partner=TensorCore.mGetEntity(t.partnerid)\n    if not partner or not partner.pos then return nil end\n    local a,b=angle(party[mine].pos),angle(partner.pos)\n    local gap=delta(b,a)\n    if abs(gap)>pi-0.02 then return nil end\n    local mid=a+gap/2\n    if not isFar then return point(mid,12.5) end\n    local offset=delta(a,mid)\n    local side=offset>0 and 1 or -1\n    if abs(offset)<0.01 then side=mine<rs.groups[2][2] and -1 or 1 end\n    return point(mid+side*math.max(abs(offset),pi/6),12.5)\nend\n-- Final local pair each stays in one stack. Their goals approach to 5m, never the middle.\nif wave==4 and role==3 then\n    if resolved then clear(\"末轮分摊判定完成, 撤线\");return end\n    local soakers=rs.groups[3]\n    local a,b=party[soakers[1]],party[soakers[2]]\n    local length=math.sqrt(dist(a.pos,b.pos))\n    local ownGroup=rs.groups[4]\n    if not rs.finalDonorID and timer>=towerAt-4 then\n        local x,y=party[ownGroup[1]].pos,party[ownGroup[2]].pos\n        local direct=dist(x,a.pos)+dist(y,b.pos)\n        local crossed=dist(x,b.pos)+dist(y,a.pos)\n        local first=mine==ownGroup[1]\n        rs.finalDonorID=((crossed<direct)==first) and b.id or a.id\n    end\n    local target=rs.pre[mine]\n    if rs.finalDonorID and length>7.5 and length<=13.5 then\n        if rs.finalDonorID==b.id then a,b=b,a end\n        local ratio=(length-5)/(2*length)\n        local candidate={x=a.pos.x+(b.pos.x-a.pos.x)*ratio,z=a.pos.z+(b.pos.z-a.pos.z)*ratio}\n        -- Stand in one 5m stack with margin, outside the other stack including player radius.\n        if dist(candidate,a.pos)<4.5^2 and dist(candidate,b.pos)>5.75^2 then target=candidate end\n    end\n    emit(\"末轮只进本人一侧分摊并靠近断线\",target);return\nend\nif not resolved then\n    emit(({\"大圈踩塔\",\"环内分摊\",\"分摊踩塔\",\"塔外接大圈\"})[role+1],rs.hold or rs.pre[mine]);return\nend\nif role==0 or role==2 then\n    local red=(role==0 and h.defColor==31583) or (role==2 and h.defColor==31584)\n    local present=TensorCore.hasBuff(party[mine],red and 3526 or 3429)\n    if present then rs.donorRotSeen=true end\n    if (rs.donorRotSeen and not present) or timer>=towerAt+10 then clear(\"本轮传毒判定完成, 撤线\");return end\n    if role==0 then\n        emit(\"大圈判定后进目标圈边\",point(angle(rs.pre[mine]),12.5))\n    else\n        emit(\"分摊判定后原位传毒\",rs.pre[mine])\n    end\n    return\nend\nlocal expected=(role==3 and h.defColor==31583) or (role==1 and h.defColor==31584)\nlocal rot,immune=expected and 3526 or 3429,expected and 3432 or 3433\nif wave==4 or TensorCore.hasBuff(party[mine],rot) or TensorCore.hasBuff(party[mine],immune) then rs.received=true end\nif not rs.received then\n    local donor=rs.boundDonorID and TensorCore.mGetEntity(rs.boundDonorID)\n    if not donor or not TensorCore.hasBuff(donor,rot) then wait(\"对应毒的来源暂不可用\");return end\n    rs.pickup={x=donor.pos.x,z=donor.pos.z}\n    emit(role==3 and \"踩塔后接大圈毒\" or \"踩塔后接分摊毒\",rs.pickup);return\nend\nif (role==1 and rs.farSeen and not far and not TensorCore.hasBuff(party[mine],3530))\n    or (role==3 and rs.nearSeen and not near and not TensorCore.hasBuff(party[mine],3529)) then\n    clear(\"本轮断线完成, 撤线\");return\nend\nif far then\n    rs.farPoint=rs.farPoint or linePoint(far,true)\n    if not rs.farPoint then wait(\"远线搭档位置暂不可用\");return end\n    rs.hold=rs.farPoint\n    emit(\"环内拉开断远线\",rs.farPoint);return\nelseif near then\n    if wave<4 then\n        local pending=false\n        for _,slot in ipairs(rs.groups[2]) do\n            if TensorCore.hasBuff(party[slot],3530) or tether(party[slot],225) then pending=true;break end\n        end\n        if pending then emit(\"接毒后原位等待远线\",rs.pickup or rs.pre[mine]);return end\n    end\n    rs.nearPoint=rs.nearPoint or linePoint(near,false)\n    if not rs.nearPoint then wait(\"近线搭档位置暂不可用\");return end\n    rs.hold=rs.nearPoint\n    emit(\"环内会合断近线\",rs.nearPoint);return\nend\nemit(\"接毒后等待本人的连线\",rs.pickup or rs.pre[mine])\n",
				executeType = 2,
				mechanicTime = 506.5,
				name = "P3 Hello World - 第3轮指路",
				timeRange = true,
				timelineIndex = 84,
				timerEndOffset = 10.3,
				timerStartOffset = -11,
				uuid = "350f5bad-2e71-16e8-850f-ee9c775a3e06",
				version = 2.1,
			},
		},
	},
	[88] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "6feb1eb9-6f8d-33af-a0b2-5efccfcb5530",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "local wave=4\nlocal stage=516.8\nlocal finish=539.5\nlocal towerAt=528.8\n-- Four copies use their own native Latent Defect timeline node; no round counter.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" then return end\nlocal h=data.topGuideHW\nif not h or h.version~=3 then return end\nlocal rs=h.rounds[wave]\nif not rs or (rs.lastTimer and timer<rs.lastTimer-0.25) then\n    rs={};h.rounds[wave]=rs\n    if h.hits[wave] and h.hits[wave].timer>timer then h.hits[wave]=nil end\nend\nrs.lastTimer=timer\nlocal now=Now()\nlocal resolved=timer>=towerAt\nlocal changed=rs.resolved~=resolved\nrs.resolved=resolved\nif not changed and rs.pulse and now>=rs.pulse and now-rs.pulse<50 then return end\nrs.pulse=now\nlocal owner=\"top-p3-hw-\"..wave\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.wait~=reason then d(\"[MuAI TOP] P3第\"..wave..\"轮等待: \"..reason);rs.wait=reason end\nend\nlocal function emit(key,p)\n    if not p then wait(\"当前落点暂不可用\");return end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[owner]={owner=owner,name=\"P3 Hello World 第\"..wave..\"轮\",key=key,\n        point={x=p.x,z=p.z},startTime=timer,endTime=finish,stage=stage,issued=timer}\n    if rs.key~=key then d(string.format(\"[MuAI TOP] P3第%d轮 %s -> %.3f,%.3f\",wave,key,p.x,p.z));rs.key=key end\n    rs.wait=nil\nend\nlocal function clear(key)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if rs.key~=key then d(\"[MuAI TOP] P3第\"..wave..\"轮 \"..key);rs.key=key end\n    rs.wait=nil\nend\nif not h.initial or not h.ids or not h.defColor then wait(\"初始八人职责未齐\");return end\nlocal party,mine={},nil\nlocal me=MuAiGuide.GetPlayer()\nif not me then wait(\"本人实体暂不可用\");return end\nfor i,id in ipairs(h.ids) do\n    local e=TensorCore.mGetEntity(id)\n    if not e or not e.pos then wait(\"本轮队员实体暂不可用\");return end\n    party[i]=e;if me.id==id then mine=i end\nend\nif not mine then wait(\"本人不在已确认职责中\");return end\nlocal pi,abs,sin,cos=math.pi,math.abs,math.sin,math.cos\nlocal function dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function angle(p) return math.atan2(p.x-100,100-p.z)%(2*pi) end\nlocal function delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function point(a,r) return {x=100+sin(a)*r,z=100-cos(a)*r} end\nlocal role=(h.initial[mine]+wave-1)%4\nif not rs.pre then\n    local towers,seen,first,last={},{},nil,nil\n    for _,a in pairs(Argus.getCurrentAOEs() or {}) do\n        if (a.aoeID==31583 or a.aoeID==31584) and a.x and a.z and a.entityID and a.startTime and a.duration then\n            local age=TimeSince(a.startTime)\n            if age>=-1000 and age<a.duration*1000+200 and not seen[a.entityID] then\n                seen[a.entityID]=true\n                towers[#towers+1]={pos={x=a.x,z=a.z},color=a.aoeID,id=a.entityID}\n                first=first and math.min(first,a.startTime) or a.startTime\n                last=last and math.max(last,a.startTime) or a.startTime\n            end\n        end\n    end\n    if #towers~=4 or last-first>500 then wait(\"同轮四塔快照未齐\");return end\n    table.sort(towers,function(a,b) return angle(a.pos)<angle(b.pos) end)\n    local def,stack,groups={},{},{{},{},{},{}}\n    for _,t in ipairs(towers) do\n        local list=t.color==h.defColor and def or stack;list[#list+1]=t\n    end\n    if #def~=2 or #stack~=2 then wait(\"两种颜色的塔必须各有两座\");return end\n    for i,r in ipairs(h.initial) do local g=groups[(r+wave-1)%4+1];g[#g+1]=i end\n    local pre,assigned={},{}\n    for r=0,3 do\n        local list=(r==0 or (r==3 and wave<4)) and def or stack\n        local group=groups[r+1]\n        local direct=dist(party[group[1]].pos,list[1].pos)+dist(party[group[2]].pos,list[2].pos)\n        local crossed=dist(party[group[1]].pos,list[2].pos)+dist(party[group[2]].pos,list[1].pos)\n        local order=crossed<direct and {2,1} or {1,2}\n        assigned[r+1]=order\n        local mid=angle({x=(list[1].pos.x+list[2].pos.x)/2,z=(list[1].pos.z+list[2].pos.z)/2})\n        for rank,slot in ipairs(group) do\n            local a=angle(list[order[rank]].pos)\n            local side=delta(a,mid)>0 and 1 or -1\n            if r==0 then pre[slot]=point(a,15.5)\n            elseif r==2 then pre[slot]=point(a-side*20*pi/180,12.5)\n            elseif r==1 or (r==3 and wave==4) then pre[slot]=point(a-side*32*pi/180,12.5)\n            else pre[slot]=point(a+side*30*pi/180,15.5) end\n        end\n    end\n    local donors={}\n    for _,r in ipairs({1,3}) do\n        local dr=r==1 and 2 or 0\n        for rank,slot in ipairs(groups[r+1]) do\n            local tower=assigned[r+1][rank]\n            local donorRank=assigned[dr+1][1]==tower and 1 or 2\n            donors[slot]=groups[dr+1][donorRank]\n        end\n    end\n    rs.pre,rs.groups,rs.donors=pre,groups,donors\nend\n-- Bind to the actual donor next to the guided lane when the players have settled.\n-- A full verdict event may confirm this identity; tower assignment is not a person assignment.\nif (role==1 or role==3) and wave<4 and timer>=towerAt-3 and not rs.boundDonorID then\n    local group=rs.groups[role==1 and 3 or 1]\n    local a,b=party[group[1]],party[group[2]]\n    rs.boundDonorID=dist(rs.pre[mine],a.pos)<=dist(rs.pre[mine],b.pos) and a.id or b.id\nend\nlocal confirmed=h.partnerHits and h.partnerHits[wave]\nif confirmed and confirmed.receiverID==me.id then rs.boundDonorID=confirmed.donorID end\nlocal function tether(e,kind)\n    local found\n    for _,t in pairs(Argus.getTethersOnEnt(e.id) or {}) do\n        if t.type==kind then\n            if found and found.partnerid~=t.partnerid then return nil,\"同类连线不唯一\" end\n            found=t\n        end\n    end\n    return found\nend\nlocal near,nearError=tether(party[mine],224)\nlocal far,farError=tether(party[mine],225)\nif nearError or farError then wait(nearError or farError);return end\nif near then rs.nearSeen=true end\nif far then rs.farSeen=true end\nlocal function linePoint(t,isFar)\n    local known=false\n    for _,id in ipairs(h.ids) do if id==t.partnerid and id~=party[mine].id then known=true;break end end\n    if not known then return nil end\n    local partner=TensorCore.mGetEntity(t.partnerid)\n    if not partner or not partner.pos then return nil end\n    local a,b=angle(party[mine].pos),angle(partner.pos)\n    local gap=delta(b,a)\n    if abs(gap)>pi-0.02 then return nil end\n    local mid=a+gap/2\n    if not isFar then return point(mid,12.5) end\n    local offset=delta(a,mid)\n    local side=offset>0 and 1 or -1\n    if abs(offset)<0.01 then side=mine<rs.groups[2][2] and -1 or 1 end\n    return point(mid+side*math.max(abs(offset),pi/6),12.5)\nend\n-- Final local pair each stays in one stack. Their goals approach to 5m, never the middle.\nif wave==4 and role==3 then\n    if resolved then clear(\"末轮分摊判定完成, 撤线\");return end\n    local soakers=rs.groups[3]\n    local a,b=party[soakers[1]],party[soakers[2]]\n    local length=math.sqrt(dist(a.pos,b.pos))\n    local ownGroup=rs.groups[4]\n    if not rs.finalDonorID and timer>=towerAt-4 then\n        local x,y=party[ownGroup[1]].pos,party[ownGroup[2]].pos\n        local direct=dist(x,a.pos)+dist(y,b.pos)\n        local crossed=dist(x,b.pos)+dist(y,a.pos)\n        local first=mine==ownGroup[1]\n        rs.finalDonorID=((crossed<direct)==first) and b.id or a.id\n    end\n    local target=rs.pre[mine]\n    if rs.finalDonorID and length>7.5 and length<=13.5 then\n        if rs.finalDonorID==b.id then a,b=b,a end\n        local ratio=(length-5)/(2*length)\n        local candidate={x=a.pos.x+(b.pos.x-a.pos.x)*ratio,z=a.pos.z+(b.pos.z-a.pos.z)*ratio}\n        -- Stand in one 5m stack with margin, outside the other stack including player radius.\n        if dist(candidate,a.pos)<4.5^2 and dist(candidate,b.pos)>5.75^2 then target=candidate end\n    end\n    emit(\"末轮只进本人一侧分摊并靠近断线\",target);return\nend\nif not resolved then\n    emit(({\"大圈踩塔\",\"环内分摊\",\"分摊踩塔\",\"塔外接大圈\"})[role+1],rs.hold or rs.pre[mine]);return\nend\nif role==0 or role==2 then\n    local red=(role==0 and h.defColor==31583) or (role==2 and h.defColor==31584)\n    local present=TensorCore.hasBuff(party[mine],red and 3526 or 3429)\n    if present then rs.donorRotSeen=true end\n    if (rs.donorRotSeen and not present) or timer>=towerAt+10 then clear(\"本轮传毒判定完成, 撤线\");return end\n    if role==0 then\n        emit(\"大圈判定后进目标圈边\",point(angle(rs.pre[mine]),12.5))\n    else\n        emit(\"分摊判定后原位传毒\",rs.pre[mine])\n    end\n    return\nend\nlocal expected=(role==3 and h.defColor==31583) or (role==1 and h.defColor==31584)\nlocal rot,immune=expected and 3526 or 3429,expected and 3432 or 3433\nif wave==4 or TensorCore.hasBuff(party[mine],rot) or TensorCore.hasBuff(party[mine],immune) then rs.received=true end\nif not rs.received then\n    local donor=rs.boundDonorID and TensorCore.mGetEntity(rs.boundDonorID)\n    if not donor or not TensorCore.hasBuff(donor,rot) then wait(\"对应毒的来源暂不可用\");return end\n    rs.pickup={x=donor.pos.x,z=donor.pos.z}\n    emit(role==3 and \"踩塔后接大圈毒\" or \"踩塔后接分摊毒\",rs.pickup);return\nend\nif (role==1 and rs.farSeen and not far and not TensorCore.hasBuff(party[mine],3530))\n    or (role==3 and rs.nearSeen and not near and not TensorCore.hasBuff(party[mine],3529)) then\n    clear(\"本轮断线完成, 撤线\");return\nend\nif far then\n    rs.farPoint=rs.farPoint or linePoint(far,true)\n    if not rs.farPoint then wait(\"远线搭档位置暂不可用\");return end\n    rs.hold=rs.farPoint\n    emit(\"环内拉开断远线\",rs.farPoint);return\nelseif near then\n    if wave<4 then\n        local pending=false\n        for _,slot in ipairs(rs.groups[2]) do\n            if TensorCore.hasBuff(party[slot],3530) or tether(party[slot],225) then pending=true;break end\n        end\n        if pending then emit(\"接毒后原位等待远线\",rs.pickup or rs.pre[mine]);return end\n    end\n    rs.nearPoint=rs.nearPoint or linePoint(near,false)\n    if not rs.nearPoint then wait(\"近线搭档位置暂不可用\");return end\n    rs.hold=rs.nearPoint\n    emit(\"环内会合断近线\",rs.nearPoint);return\nend\nemit(\"接毒后等待本人的连线\",rs.pickup or rs.pre[mine])\n",
				executeType = 2,
				mechanicTime = 527.8,
				name = "P3 Hello World - 第4轮指路",
				timeRange = true,
				timelineIndex = 88,
				timerEndOffset = 11.7,
				timerStartOffset = -11,
				uuid = "379ca859-ba5e-0c36-9d20-f46e500e3206",
				version = 2.1,
			},
		},
	},
	[93] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Misc",
							conditions = 
							{
								
								{
									"f08d1865-e6fd-fb22-ae4d-dfaf4a2893ba",
									true,
								},
							},
							gVar = "ACR_TensorMagnum2_CD",
							setTarget = true,
							uuid = "5d50b382-5949-35d1-85e5-4afde633a3e0",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							buffCheckType = 5,
							buffIDList = 
							{
								3452,
								3453,
							},
							category = "Self",
							matchAnyBuff = true,
							uuid = "f08d1865-e6fd-fb22-ae4d-dfaf4a2893ba",
							version = 5,
						},
					},
				},
				mechanicTime = 571.4,
				name = "untarget",
				timeRange = true,
				timelineIndex = 93,
				timerStartOffset = -1.5,
				uuid = "1b94d80e-c692-5ed5-a173-60658ea7b585",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p3TVside = \"R\"\ndata.p3TVme = true\n-- SendTextCommand(\"/e 右小电视\")\nself.used = true",
							conditions = 
							{
								
								{
									"d04f19d5-783b-6b08-a8fd-958c7a3e2289",
									true,
								},
							},
							endIfUsed = true,
							gVar = "ACR_TensorMagnum2_CD",
							name = "R side",
							uuid = "a5f45a24-a190-40af-ab24-badc1fb9e63b",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p3TVside = \"L\"\ndata.p3TVme = true\n-- SendTextCommand(\"/e 左小电视\")\nself.used = true",
							conditions = 
							{
								
								{
									"9d5c4d19-c3b8-cb66-a07c-6ae26c12f832",
									true,
								},
							},
							endIfUsed = true,
							gVar = "ACR_TensorMagnum2_CD",
							name = "L side",
							uuid = "58706f67-db41-e572-90fc-39539f49bf4c",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p3TVme = false\n-- SendTextCommand(\"/e 无电视\")\nself.used = true",
							conditions = 
							{
								
								{
									"ac34d40c-635e-aae6-9afa-0702a7d622c7",
									true,
								},
								
								{
									"d04f19d5-783b-6b08-a8fd-958c7a3e2289",
									false,
								},
								
								{
									"9d5c4d19-c3b8-cb66-a07c-6ae26c12f832",
									false,
								},
							},
							endIfUsed = true,
							gVar = "ACR_TensorMagnum2_CD",
							name = "no TV",
							uuid = "3409da7e-7f11-870d-be7c-0b2bdbf89acc",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							buffCheckType = 5,
							buffID = 3452,
							buffIDList = 
							{
								3452,
								3453,
							},
							category = "Party",
							matchAnyBuff = true,
							name = "buff ready",
							partyTargetNumber = 3,
							partyTargetSubType = "Number",
							uuid = "ac34d40c-635e-aae6-9afa-0702a7d622c7",
							version = 5,
						},
					},
					
					{
						data = 
						{
							buffID = 3452,
							category = "Self",
							name = "R",
							uuid = "d04f19d5-783b-6b08-a8fd-958c7a3e2289",
							version = 5,
						},
					},
					
					{
						data = 
						{
							buffID = 3453,
							category = "Self",
							name = "L",
							uuid = "9d5c4d19-c3b8-cb66-a07c-6ae26c12f832",
							version = 5,
						},
					},
				},
				mechanicTime = 571.4,
				name = "my TV side",
				timeRange = true,
				timelineIndex = 93,
				timerEndOffset = -3.5,
				timerStartOffset = -15,
				uuid = "836fbbe2-6729-88d6-9d5d-98c5ad571bae",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trQueue = data.MuAiGuideTopQueue_eefb736d_0c01b8dc\nif not trQueue then trQueue = {}; data.MuAiGuideTopQueue_eefb736d_0c01b8dc = trQueue end\nlocal trKey = tostring(eventArgs.entityID) .. \":\" .. tostring(eventArgs.spellID) .. \":\" .. tostring(eventArgs.targetID)\nlocal trState = trQueue[trKey]\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    trQueue[trKey] = trState\nend\ntrState.lastTimer = trTime\nlocal id=eventArgs.spellID\nlocal timer=TensorReactions_CurrentTimer\nif id~=31595 and id~=31596 then trQueue[trKey] = nil; self.used = true;return end\nif type(timer)~=\"number\" then trQueue[trKey] = nil; self.used = true;return end\nlocal side=id==31595 and \"R\" or \"L\"\ndata.p3bossTVside=side\nlocal e=TensorCore.mGetEntity(eventArgs.entityID)\nlocal p=e and e.pos\nif not p then\n    if not trState.waitAt then trState.waitAt=Now();d(\"[MuAI TOP] P3电视施法者坐标暂未到达\") end\n    if TimeSince(trState.waitAt)>1000 then d(\"[MuAI TOP] P3电视本次施法输入超时\");trQueue[trKey] = nil; self.used = true end\n    return\nend\nlocal duration=eventArgs.channelTimeMax\nif type(duration)~=\"number\" or duration<=0 then\n    d(\"[MuAI TOP] P3电视读条时长无效\");trQueue[trKey] = nil; self.used = true;return\nend\ndata.topGuideP3TV={version=1,side=side,sourceID=e.id,spellID=id,castTimer=timer,\n    endTimer=math.min(571.9,timer+duration),center={x=p.x,z=p.z},heading=p.h}\nd(\"[MuAI TOP] P3电视读条输入就绪: \"..side)\ntrQueue[trKey] = nil; self.used = true\n",
							conditions = 
							{
								
								{
									"f65dff87-65ef-7d71-8c91-10b9bd08b054",
									true,
								},
							},
							name = "保存电视施法输入",
							uuid = "0c01b8dc-f458-793a-8232-5e8c649cc27b",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "探测式波动炮读条",
							spellIDList = 
							{
								31595,
								31596,
							},
							uuid = "f65dff87-65ef-7d71-8c91-10b9bd08b054",
							version = 5,
						},
					},
				},
				eventType = 3,
				mechanicTime = 571.4,
				name = "P3 小电视 - 读条输入",
				timeRange = true,
				timelineIndex = 93,
				timerEndOffset = -2,
				timerStartOffset = -12,
				uuid = "eefb736d-8810-7c9d-99e7-f7b25614aa43",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "local owner=\"top-p3-monitor\"\nlocal timer=TensorReactions_CurrentTimer\nlocal s=data.topGuideP3TV\nif type(timer)~=\"number\" or not s or s.version~=1 then return end\nif s.hitTimer or timer>=s.endTimer+0.15 or timer<s.castTimer-0.25 then\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    return\nend\nif s.fixedPublished and not s.wait then return end\nlocal now=Now()\nif s.pulse and now>=s.pulse and now-s.pulse<150 then return end\ns.pulse=now\nlocal function wait(reason)\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[owner]=nil end\n    if s.wait~=reason then d(\"[MuAI TOP] P3电视等待: \"..reason);s.wait=reason end\nend\nlocal me=MuAiGuide.GetPlayer()\nlocal names={\"H1\",\"MT\",\"ST\",\"D1\",\"D2\",\"D3\",\"D4\",\"H2\"}\nlocal party=MuAiGuide.Party\nif not me or not party then wait(\"MuAi职责暂未就绪\");return end\nif not s.assignment then\n    local tv,plain,seen={},{},{}\n    for _,name in ipairs(names) do\n        local id=party[name] and party[name].id\n        local e=id and TensorCore.mGetEntity(id)\n        if not e or not e.pos or seen[id] then wait(\"八人职责未齐\");return end\n        seen[id]=true\n        local right=TensorCore.hasBuff(e,3452)\n        local left=TensorCore.hasBuff(e,3453)\n        if right and left then wait(\"电视方向状态冲突\");return end\n        local list=(right or left) and tv or plain\n        list[#list+1]={id=id,side=right and \"R\" or (left and \"L\" or nil)}\n    end\n    if #tv~=3 or #plain~=5 then wait(\"三名电视与五名未点名者未齐\");return end\n    local assignment={}\n    for rank,e in ipairs(tv) do assignment[e.id]={rank=rank,tv=true,side=e.side} end\n    for rank,e in ipairs(plain) do assignment[e.id]={rank=rank,tv=false} end\n    s.assignment=assignment\nend\nlocal own=s.assignment[me.id]\nif not own then wait(\"本人不在电视职责中\");return end\n-- Local Moogle fixed-side pattern. Keep 7m spreads clear; TV1 stays near the edge.\nlocal safe=s.side==\"L\" and 1 or -1\nlocal x,z\nif own.tv then\n    if own.rank==1 then x,z=3.5*safe,-18\n    elseif own.rank==2 then x,z=-13,-5\n    else x,z=-13,5 end\nelse\n    if own.rank==1 then x,z=0.75*safe,-10\n    elseif own.rank==2 then x,z=11.3,0\n    elseif own.rank==3 then x,z=19,0\n    elseif own.rank==4 then x,z=0.75*safe,10\n    else x,z=0.75*safe,19 end\nend\nlocal h=s.heading\nlocal px=s.center.x-math.cos(h)*x-math.sin(h)*z\nlocal pz=s.center.z+math.sin(h)*x-math.cos(h)*z\nif own.tv then\n    local heading\n    if own.rank==1 then heading=own.side==s.side and 2*math.pi or math.pi\n    elseif own.rank==2 then heading=own.side==\"L\" and math.pi/2 or -math.pi/2\n    else heading=own.side==\"L\" and -math.pi/2 or math.pi/2 end\n    -- Supply the existing marked-only face-lock path; add no new game-control call.\n    data[\"p3TVheadbind\"..own.rank]=(heading+h-math.pi)%(2*math.pi)\nend\nlocal key=(own.tv and \"电视\" or \"无点名\")..own.rank\ndata.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\ndata.topMuAiFrameGuides[owner]={owner=owner,name=\"P3 小电视 - \"..key,key=key,\n    point={x=px,z=pz},startTime=timer,endTime=math.min(571.9,s.endTimer+0.15),stage=561.4,issued=timer}\nif s.key~=key then d(string.format(\"[MuAI TOP] P3电视 %s -> %.3f,%.3f\",key,px,pz));s.key=key end\ns.wait=nil\ns.fixedPublished=true\n",
				executeType = 2,
				mechanicTime = 571.4,
				name = "P3 小电视 - 八人顺位指路",
				timeRange = true,
				timelineIndex = 93,
				timerEndOffset = 0.5,
				timerStartOffset = -11,
				uuid = "b02b52cd-d170-faca-b7be-a2b4a3e8e03e",
				version = 2.1,
			},
			inheritedIndex = 4,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "TensorCore.API.TensorACR.setLockFaceHeading(data.p3TVheadbind1)\ndata.p3tvheadready = true\n-- SendTextCommand(\"/e set bind1 Heading: \"..data.p3TVheadbind1..\"\")\n\nTensorCore.API.TensorACR.toggleLockFace(true)\nself.used = true",
							conditions = 
							{
								
								{
									"91c559ba-e200-bc39-9fb6-7bb27761b861",
									true,
								},
								
								{
									"89908348-b065-4627-a1bc-142e29d61981",
									true,
								},
								
								{
									"82bf9d69-8067-4663-b9ca-3284f7702fd3",
									true,
								},
							},
							endIfUsed = true,
							gVar = "ACR_TensorMagnum2_CD",
							name = "bind 1",
							uuid = "59304e9f-7021-04f7-a426-b80ed792493e",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "TensorCore.API.TensorACR.setLockFaceHeading(data.p3TVheadbind2)\ndata.p3tvheadready = true\n-- SendTextCommand(\"/e set bind2 Heading: \"..data.p3TVheadbind2..\"\")\n\nTensorCore.API.TensorACR.toggleLockFace(true)\nself.used = true",
							conditions = 
							{
								
								{
									"91c559ba-e200-bc39-9fb6-7bb27761b861",
									true,
								},
								
								{
									"89908348-b065-4627-a1bc-142e29d61981",
									true,
								},
								
								{
									"fa575485-4bdf-ffdf-9669-c41ec529431b",
									true,
								},
							},
							endIfUsed = true,
							name = "bind 2",
							uuid = "c47e3715-0a96-90cd-8a2c-a3a6669a8f34",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "TensorCore.API.TensorACR.setLockFaceHeading(data.p3TVheadbind3)\ndata.p3tvheadready = true\n-- SendTextCommand(\"/e set bind3 Heading: \"..data.p3TVheadbind3..\"\")\n\nTensorCore.API.TensorACR.toggleLockFace(true)\nself.used = true",
							conditions = 
							{
								
								{
									"91c559ba-e200-bc39-9fb6-7bb27761b861",
									true,
								},
								
								{
									"89908348-b065-4627-a1bc-142e29d61981",
									true,
								},
								
								{
									"791af91f-dc4c-7cea-a374-b5210a4fef2b",
									true,
								},
							},
							endIfUsed = true,
							name = "bind 3",
							uuid = "deb94f63-cccd-1848-ae35-7a7d45fae9f9",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Party",
							channelCheckTimeRemain = 1.5,
							channelCheckType = 3,
							comparator = 2,
							conditionType = 5,
							partyTargetType = "Event Entity",
							uuid = "91c559ba-e200-bc39-9fb6-7bb27761b861",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Event",
							eventArgOptionType = 3,
							eventArgType = 2,
							spellIDList = 
							{
								31595,
								31596,
							},
							uuid = "89908348-b065-4627-a1bc-142e29d61981",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return TensorCore.mGetPlayer().marker == 6 and data.p3TVheadbind1 ~= nil",
							name = "bind 1",
							uuid = "82bf9d69-8067-4663-b9ca-3284f7702fd3",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return TensorCore.mGetPlayer().marker == 7 and data.p3TVheadbind2 ~= nil",
							name = "bind 2",
							uuid = "fa575485-4bdf-ffdf-9669-c41ec529431b",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return TensorCore.mGetPlayer().marker == 8 and data.p3TVheadbind3 ~= nil",
							name = "bind 3",
							uuid = "791af91f-dc4c-7cea-a374-b5210a4fef2b",
							version = 5,
						},
					},
				},
				eventType = 3,
				mechanicTime = 571.4,
				name = "Lock Face mark",
				timeRange = true,
				timelineIndex = 93,
				timerEndOffset = 5,
				timerOffset = -3,
				timerStartOffset = -15,
				uuid = "53af338e-5d79-a746-ad50-c0ac6843a9ce",
				version = 2.1,
			},
			inheritedIndex = 5,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "TensorCore.API.TensorACR.toggleLockFace(false)\nself.used = true",
							conditions = 
							{
								
								{
									"f8b8eb36-675b-b833-8551-40bc360a68cf",
									true,
								},
							},
							name = "off",
							uuid = "9e2c54be-0bde-6201-8bfd-44bd08de14cd",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Misc",
							conditions = 
							{
								
								{
									"f8b8eb36-675b-b833-8551-40bc360a68cf",
									true,
								},
							},
							setTarget = true,
							targetType = "Enemy",
							uuid = "e0cf7073-748a-6819-91ef-f10a27688af5",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							buffCheckType = 6,
							buffID = 2534,
							buffIDList = 
							{
								3452,
								3453,
							},
							category = "Self",
							name = "TV done",
							uuid = "f8b8eb36-675b-b833-8551-40bc360a68cf",
							version = 5,
						},
					},
				},
				mechanicTime = 571.4,
				name = "Lock Face off",
				timeRange = true,
				timelineIndex = 93,
				timerEndOffset = 10,
				timerOffset = -2,
				timerStartOffset = -2,
				uuid = "b9461d80-d636-0e76-8f53-78a69a646577",
				version = 2.1,
			},
			inheritedIndex = 6,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "SendTextCommand(\"/mk bind <me>\")\nSendTextCommand(\"/e mk bind <me>\")\n\nself.used = true",
							conditions = 
							{
								
								{
									"d54d5a28-e807-ebd4-bd91-185e70a2ad14",
									true,
								},
								
								{
									"af6e977c-ffec-bb5f-b020-15856b996cb3",
									true,
								},
								
								{
									"301de598-a0e3-f73e-947d-17380bf9095e",
									true,
								},
								
								{
									"4cdb67ce-547d-10f6-824d-49a0d64e2517",
									true,
								},
								
								{
									"01826ad3-9e77-e358-8b92-d6b68898732d",
									true,
								},
							},
							name = "have TV",
							uuid = "ab376f79-6a6e-ad51-abce-e7784cbf0105",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "SendTextCommand(\"/mk attack <me>\")\nSendTextCommand(\"/e mk attack <me>\")\n\nself.used = true",
							conditions = 
							{
								
								{
									"d54d5a28-e807-ebd4-bd91-185e70a2ad14",
									true,
								},
								
								{
									"af6e977c-ffec-bb5f-b020-15856b996cb3",
									true,
								},
								
								{
									"301de598-a0e3-f73e-947d-17380bf9095e",
									true,
								},
								
								{
									"4cdb67ce-547d-10f6-824d-49a0d64e2517",
									false,
								},
								
								{
									"01826ad3-9e77-e358-8b92-d6b68898732d",
									true,
								},
							},
							name = "no TV",
							uuid = "6c2b32f9-c778-e853-bd7b-27e66e373b52",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Party",
							channelCheckTimeRemain = 7.5,
							channelCheckType = 3,
							conditionType = 5,
							partyTargetType = "Event Entity",
							uuid = "d54d5a28-e807-ebd4-bd91-185e70a2ad14",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Event",
							eventArgOptionType = 3,
							eventArgType = 2,
							spellIDList = 
							{
								31595,
								31596,
							},
							uuid = "af6e977c-ffec-bb5f-b020-15856b996cb3",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return TensorCore.mGetPlayer().marker == 0",
							name = "self no marker",
							uuid = "301de598-a0e3-f73e-947d-17380bf9095e",
							version = 5,
						},
					},
					
					{
						data = 
						{
							buffCheckType = 5,
							buffIDList = 
							{
								3452,
								3453,
							},
							category = "Self",
							matchAnyBuff = true,
							name = "TV",
							uuid = "4cdb67ce-547d-10f6-824d-49a0d64e2517",
							version = 5,
						},
					},
					
					{
						data = 
						{
							buffCheckType = 5,
							buffID = 3452,
							buffIDList = 
							{
								3452,
								3453,
							},
							category = "Party",
							matchAnyBuff = true,
							name = "buff ready",
							partyTargetNumber = 3,
							partyTargetSubType = "Number",
							uuid = "01826ad3-9e77-e358-8b92-d6b68898732d",
							version = 5,
						},
					},
				},
				enabled = false,
				eventType = 3,
				loop = true,
				mechanicTime = 571.4,
				name = "mark self p32",
				timeRange = true,
				timelineIndex = 93,
				timerEndOffset = -3.5,
				timerStartOffset = -15,
				uuid = "b5de825e-fceb-df50-a6a5-d3e2ffd1f668",
				version = 2.1,
			},
			inheritedIndex = 7,
		},
	},
	[102] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "762b52d4-ac15-b6f7-aabf-a38344eef06d",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<618.4 or top_timer>=627.5 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"314d32a9-1947-c7b8-bee4-4047219c58f4\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"314d32a9-1947-c7b8-bee4-4047219c58f4\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"314d32a9-1947-c7b8-bee4-4047219c58f4\"\nlocal top_frame_name=\"P4 第一轮 - 分散和分摊\"\nlocal top_frame_stage=618.4\nlocal top_frame_end=627.5\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_p4(wave)\n    if not top_begin(\"P4 波动炮第\"..wave..\"轮\",wave==3 and 19000 or 9000) then return end\n    if not top_runtime.p4Role then\n        local party,reason,mine,byId=top_party()\n        if not party then top_wait(reason) return end\n        top_runtime.p4Role={mine=mine,byId=byId}\n    end\n    local mine=top_runtime.p4Role.mine\n    local state=data.topGuideP4 and data.topGuideP4[wave]\n    -- User corrected the swapped MuAi tank assignment: MT west, ST east.\n    local west={true,true,false,true,false,true,false,false}\n    local spreadAngles={11*pi/8,13*pi/8,3*pi/8,5*pi/4,3*pi/4,3*pi/2,pi/2,5*pi/8}\n    if not state or not state.firstProteanAt or TimeSince(state.firstProteanAt)<120 then\n        if top_runtime.guideKey~=\"八方引导等实际命中\" or top_runtime.guideWait then\n            top_emit(\"八方引导等实际命中\",top_point(spreadAngles[mine],13),1300)\n        end\n        return\n    end\n    if not state or not state.targets or #state.targets~=2 then\n        top_wait(\"两条分摊点名未齐\") return\n    end\n    if top_runtime.p4West==nil then\n    local ids={}\n    for _,id in ipairs(state.targets) do ids[id]=true end\n    local a,b=state.targets[1],state.targets[2]\n    local roleById=top_runtime.p4Role.byId\n    a,b=roleById[a],roleById[b]\n    if not a or not b then top_wait(\"分摊点名不属于完整职责表\") return end\n    if west[a]==west[b] then\n        local rank={[2]=1,[3]=1,[6]=2,[7]=2,[1]=3,[8]=3,[4]=4,[5]=4}\n        local adjust=(rank[a]>rank[b] or (rank[a]==rank[b] and a>b)) and a or b\n        local opposite=west[a] and 5 or 4\n        west[adjust],west[opposite]=not west[adjust],not west[opposite]\n    end\n    top_runtime.p4West=west[mine]\n    end\n    local rings=data.topGuideP4Rings\n    local radius=14\n    local inner=rings and ((wave==2 and rings.cycle==1) or (wave==3 and rings.cycle==2))\n        and rings.second and (not rings.last or (wave==3 and state.stackHitAt))\n    if inner then radius=10.5 end\n    if wave==3 and rings and rings.cycle>=2 and rings.last and state.stackHitAt\n        and rings.lastAt and TimeSince(rings.lastAt)>500 then top_runtime.used=true return end\n    local key=inner and \"进环内避开第三圈\" or \"调整后四人分摊\"\n    if top_runtime.guideKey~=key or top_runtime.guideWait then\n        top_emit(key,top_point(top_runtime.p4West and 9*pi/8 or 7*pi/8,radius),1400)\n    end\nend\ntop_p4(1)\n",
				executeType = 2,
				mechanicTime = 621.4,
				name = "P4 第一轮 - 分散和分摊",
				timeRange = true,
				timelineIndex = 102,
				timerEndOffset = 6.1,
				timerStartOffset = -3,
				uuid = "314d32a9-1947-c7b8-bee4-4047219c58f4",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideP4=data.topGuideP4 or {}\ndata.topGuideP4[1]={targets={},seen={}}\ndata.topGuideP4Rings={cycle=0,second=false,last=false}\nself.used=true\n",
							name = "动态指路",
							uuid = "db376e6f-48d1-a6a6-a67c-267dacdd3074",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 621.4,
				name = "P4 第1轮 - 点名初始化",
				timeRange = true,
				timelineIndex = 102,
				timerEndOffset = -5,
				timerStartOffset = -9,
				uuid = "b5695012-5f31-921c-9316-3221ba681bd1",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideP4 and data.topGuideP4[1]\nlocal id=eventArgs.targetID\nif s and id and id>0 and not s.seen[id] then\n    s.seen[id]=true;s.targets[#s.targets+1]=id\n    d(\"[MuAI TOP] P4第1轮分摊接收: \"..#s.targets..\"/2\")\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"98ca66af-f4bb-c628-8c94-cd634772b061",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "2ca4dfe9-d878-004b-82f4-f0a59afb9c3e",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								22393,
							},
							uuid = "98ca66af-f4bb-c628-8c94-cd634772b061",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 621.4,
				name = "P4 第1轮 - 分摊点名接收",
				timeRange = true,
				timelineIndex = 102,
				timerEndOffset = 0.5,
				timerStartOffset = -7,
				uuid = "14772052-5255-b553-862b-e8fd489295c0",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideP4 and data.topGuideP4[1]\nif s then\n    if eventArgs.spellID==31614 then s.firstProteanAt=s.firstProteanAt or Now()\n    elseif eventArgs.spellID==31615 then s.stackHitAt=s.stackHitAt or Now() end\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"e522916b-b704-3cbb-ae7a-d31c658a2dd5",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "df1fb759-ba64-f9e2-9f2e-8487ed01da5b",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31614,
								31615,
							},
							uuid = "e522916b-b704-3cbb-ae7a-d31c658a2dd5",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 621.4,
				name = "P4 第1轮 - 八方与分摊命中",
				timeRange = true,
				timelineIndex = 102,
				timerEndOffset = 6.1,
				timerStartOffset = -3,
				uuid = "ef3e93dc-3605-5841-81fe-6c2b551937f7",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideP4Rings\nif s then\n    if eventArgs.spellID==31567 and (not s.firstAt or TimeSince(s.firstAt)>1000) then\n        s.cycle=s.cycle+1;s.firstAt=Now();s.second=false;s.third=false;s.last=false\n    elseif eventArgs.spellID==31568 then s.second=true\n    elseif eventArgs.spellID==31569 then s.third=true\n    elseif eventArgs.spellID==31570 then s.last=true;s.lastAt=Now() end\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"116955dd-08ce-59c6-89e9-bbb1417a1f3f",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "4ac048e4-e1bd-4344-af55-510fc823867d",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31567,
								31568,
								31569,
								31570,
							},
							uuid = "116955dd-08ce-59c6-89e9-bbb1417a1f3f",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 621.4,
				name = "P4 扩散波动炮 - 命中接收",
				timeRange = true,
				timelineIndex = 102,
				timerEndOffset = 36,
				uuid = "b2bf32b3-08c8-0271-bcdd-154b19219368",
				version = 2.1,
			},
		},
	},
	[108] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "3bbb8d68-728a-8441-a953-a3ae205316ee",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<628.5 or top_timer>=637.6 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"9196363e-8660-1eec-ba4d-9d1ab0e7ceba\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"9196363e-8660-1eec-ba4d-9d1ab0e7ceba\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"9196363e-8660-1eec-ba4d-9d1ab0e7ceba\"\nlocal top_frame_name=\"P4 第二轮 - 分散和分摊\"\nlocal top_frame_stage=628.5\nlocal top_frame_end=637.6\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_p4(wave)\n    if not top_begin(\"P4 波动炮第\"..wave..\"轮\",wave==3 and 19000 or 9000) then return end\n    if not top_runtime.p4Role then\n        local party,reason,mine,byId=top_party()\n        if not party then top_wait(reason) return end\n        top_runtime.p4Role={mine=mine,byId=byId}\n    end\n    local mine=top_runtime.p4Role.mine\n    local state=data.topGuideP4 and data.topGuideP4[wave]\n    -- User corrected the swapped MuAi tank assignment: MT west, ST east.\n    local west={true,true,false,true,false,true,false,false}\n    local spreadAngles={11*pi/8,13*pi/8,3*pi/8,5*pi/4,3*pi/4,3*pi/2,pi/2,5*pi/8}\n    if not state or not state.firstProteanAt or TimeSince(state.firstProteanAt)<120 then\n        if top_runtime.guideKey~=\"八方引导等实际命中\" or top_runtime.guideWait then\n            top_emit(\"八方引导等实际命中\",top_point(spreadAngles[mine],13),1300)\n        end\n        return\n    end\n    if not state or not state.targets or #state.targets~=2 then\n        top_wait(\"两条分摊点名未齐\") return\n    end\n    if top_runtime.p4West==nil then\n    local ids={}\n    for _,id in ipairs(state.targets) do ids[id]=true end\n    local a,b=state.targets[1],state.targets[2]\n    local roleById=top_runtime.p4Role.byId\n    a,b=roleById[a],roleById[b]\n    if not a or not b then top_wait(\"分摊点名不属于完整职责表\") return end\n    if west[a]==west[b] then\n        local rank={[2]=1,[3]=1,[6]=2,[7]=2,[1]=3,[8]=3,[4]=4,[5]=4}\n        local adjust=(rank[a]>rank[b] or (rank[a]==rank[b] and a>b)) and a or b\n        local opposite=west[a] and 5 or 4\n        west[adjust],west[opposite]=not west[adjust],not west[opposite]\n    end\n    top_runtime.p4West=west[mine]\n    end\n    local rings=data.topGuideP4Rings\n    local radius=14\n    local inner=rings and ((wave==2 and rings.cycle==1) or (wave==3 and rings.cycle==2))\n        and rings.second and (not rings.last or (wave==3 and state.stackHitAt))\n    if inner then radius=10.5 end\n    if wave==3 and rings and rings.cycle>=2 and rings.last and state.stackHitAt\n        and rings.lastAt and TimeSince(rings.lastAt)>500 then top_runtime.used=true return end\n    local key=inner and \"进环内避开第三圈\" or \"调整后四人分摊\"\n    if top_runtime.guideKey~=key or top_runtime.guideWait then\n        top_emit(key,top_point(top_runtime.p4West and 9*pi/8 or 7*pi/8,radius),1400)\n    end\nend\ntop_p4(2)\n",
				executeType = 2,
				mechanicTime = 631.5,
				name = "P4 第二轮 - 分散和分摊",
				timeRange = true,
				timelineIndex = 108,
				timerEndOffset = 6.1,
				timerStartOffset = -3,
				uuid = "9196363e-8660-1eec-ba4d-9d1ab0e7ceba",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideP4=data.topGuideP4 or {}\ndata.topGuideP4[2]={targets={},seen={}}\nself.used=true\n",
							name = "动态指路",
							uuid = "c69096e9-dec2-1eab-8072-1f77f7d3cac1",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 631.5,
				name = "P4 第2轮 - 点名初始化",
				timeRange = true,
				timelineIndex = 108,
				timerEndOffset = -5,
				timerStartOffset = -9,
				uuid = "be4258a4-9241-3473-a891-875e3933d1db",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideP4 and data.topGuideP4[2]\nlocal id=eventArgs.targetID\nif s and id and id>0 and not s.seen[id] then\n    s.seen[id]=true;s.targets[#s.targets+1]=id\n    d(\"[MuAI TOP] P4第2轮分摊接收: \"..#s.targets..\"/2\")\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"6a4de61a-c01b-9cf7-945c-9863fde2d420",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "6f804423-a625-afb2-b773-c779a612aadb",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								22393,
							},
							uuid = "6a4de61a-c01b-9cf7-945c-9863fde2d420",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 631.5,
				name = "P4 第2轮 - 分摊点名接收",
				timeRange = true,
				timelineIndex = 108,
				timerEndOffset = 0.5,
				timerStartOffset = -7,
				uuid = "a24f6660-09f3-96c1-bdab-c4d8b3d5601d",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideP4 and data.topGuideP4[2]\nif s then\n    if eventArgs.spellID==31614 then s.firstProteanAt=s.firstProteanAt or Now()\n    elseif eventArgs.spellID==31615 then s.stackHitAt=s.stackHitAt or Now() end\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"4f70728f-c780-01e3-adf6-c2af9c8df8f0",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "d35fc5e5-41d4-85fb-858e-dbb0d9ef952b",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31614,
								31615,
							},
							uuid = "4f70728f-c780-01e3-adf6-c2af9c8df8f0",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 631.5,
				name = "P4 第2轮 - 八方与分摊命中",
				timeRange = true,
				timelineIndex = 108,
				timerEndOffset = 6.1,
				timerStartOffset = -3,
				uuid = "a57fc432-a9bc-2828-9e53-4722307e2672",
				version = 2.1,
			},
		},
	},
	[114] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "7d06357d-6ed9-9dab-b1a2-50541dae629e",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<638.6 or top_timer>=657.7 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"3b252504-a245-d94f-81d2-1821033d4d3e\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"3b252504-a245-d94f-81d2-1821033d4d3e\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"3b252504-a245-d94f-81d2-1821033d4d3e\"\nlocal top_frame_name=\"P4 第三轮 - 分散和分摊\"\nlocal top_frame_stage=638.6\nlocal top_frame_end=657.7\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_p4(wave)\n    if not top_begin(\"P4 波动炮第\"..wave..\"轮\",wave==3 and 19000 or 9000) then return end\n    if not top_runtime.p4Role then\n        local party,reason,mine,byId=top_party()\n        if not party then top_wait(reason) return end\n        top_runtime.p4Role={mine=mine,byId=byId}\n    end\n    local mine=top_runtime.p4Role.mine\n    local state=data.topGuideP4 and data.topGuideP4[wave]\n    -- User corrected the swapped MuAi tank assignment: MT west, ST east.\n    local west={true,true,false,true,false,true,false,false}\n    local spreadAngles={11*pi/8,13*pi/8,3*pi/8,5*pi/4,3*pi/4,3*pi/2,pi/2,5*pi/8}\n    if not state or not state.firstProteanAt or TimeSince(state.firstProteanAt)<120 then\n        if top_runtime.guideKey~=\"八方引导等实际命中\" or top_runtime.guideWait then\n            top_emit(\"八方引导等实际命中\",top_point(spreadAngles[mine],13),1300)\n        end\n        return\n    end\n    if not state or not state.targets or #state.targets~=2 then\n        top_wait(\"两条分摊点名未齐\") return\n    end\n    if top_runtime.p4West==nil then\n    local ids={}\n    for _,id in ipairs(state.targets) do ids[id]=true end\n    local a,b=state.targets[1],state.targets[2]\n    local roleById=top_runtime.p4Role.byId\n    a,b=roleById[a],roleById[b]\n    if not a or not b then top_wait(\"分摊点名不属于完整职责表\") return end\n    if west[a]==west[b] then\n        local rank={[2]=1,[3]=1,[6]=2,[7]=2,[1]=3,[8]=3,[4]=4,[5]=4}\n        local adjust=(rank[a]>rank[b] or (rank[a]==rank[b] and a>b)) and a or b\n        local opposite=west[a] and 5 or 4\n        west[adjust],west[opposite]=not west[adjust],not west[opposite]\n    end\n    top_runtime.p4West=west[mine]\n    end\n    local rings=data.topGuideP4Rings\n    local radius=14\n    local inner=rings and ((wave==2 and rings.cycle==1) or (wave==3 and rings.cycle==2))\n        and rings.second and (not rings.last or (wave==3 and state.stackHitAt))\n    if inner then radius=10.5 end\n    if wave==3 and rings and rings.cycle>=2 and rings.last and state.stackHitAt\n        and rings.lastAt and TimeSince(rings.lastAt)>500 then top_runtime.used=true return end\n    local key=inner and \"进环内避开第三圈\" or \"调整后四人分摊\"\n    if top_runtime.guideKey~=key or top_runtime.guideWait then\n        top_emit(key,top_point(top_runtime.p4West and 9*pi/8 or 7*pi/8,radius),1400)\n    end\nend\ntop_p4(3)\n",
				executeType = 2,
				mechanicTime = 641.6,
				name = "P4 第三轮 - 分散和分摊",
				timeRange = true,
				timelineIndex = 114,
				timerEndOffset = 16.1,
				timerStartOffset = -3,
				uuid = "3b252504-a245-d94f-81d2-1821033d4d3e",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideP4=data.topGuideP4 or {}\ndata.topGuideP4[3]={targets={},seen={}}\nself.used=true\n",
							name = "动态指路",
							uuid = "5404d21b-988f-9598-bf5a-4291656f42ba",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 641.6,
				name = "P4 第3轮 - 点名初始化",
				timeRange = true,
				timelineIndex = 114,
				timerEndOffset = -5,
				timerStartOffset = -9,
				uuid = "533d7707-3b99-2f30-b9df-84e3e2c92ff8",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideP4 and data.topGuideP4[3]\nlocal id=eventArgs.targetID\nif s and id and id>0 and not s.seen[id] then\n    s.seen[id]=true;s.targets[#s.targets+1]=id\n    d(\"[MuAI TOP] P4第3轮分摊接收: \"..#s.targets..\"/2\")\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"120c803f-c437-3436-aedf-9025686278c9",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "3dfff721-a16c-cb7c-bce6-2fc66248308b",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								22393,
							},
							uuid = "120c803f-c437-3436-aedf-9025686278c9",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 641.6,
				name = "P4 第3轮 - 分摊点名接收",
				timeRange = true,
				timelineIndex = 114,
				timerEndOffset = 0.5,
				timerStartOffset = -7,
				uuid = "94140cdd-d10e-55af-a20d-d9a57e913572",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideP4 and data.topGuideP4[3]\nif s then\n    if eventArgs.spellID==31614 then s.firstProteanAt=s.firstProteanAt or Now()\n    elseif eventArgs.spellID==31615 then s.stackHitAt=s.stackHitAt or Now() end\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"3bf0ec94-3582-ce24-a7bf-bfa3e0dc0975",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "b3bc10ad-9a37-d4b9-8f91-4238cdfbddcc",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31614,
								31615,
							},
							uuid = "3bf0ec94-3582-ce24-a7bf-bfa3e0dc0975",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 641.6,
				name = "P4 第3轮 - 八方与分摊命中",
				timeRange = true,
				timelineIndex = 114,
				timerEndOffset = 6.1,
				timerStartOffset = -3,
				uuid = "ed21a538-2807-9f09-bbd8-0aaa2fbdb7ce",
				version = 2.1,
			},
		},
	},
	[127] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "b95d128a-a483-c1a7-9114-28842f065b1b",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<718.6 or top_timer>=727.2 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"2cb99be8-d2e3-90d9-9cf8-6ced4c9ae681\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"2cb99be8-d2e3-90d9-9cf8-6ced4c9ae681\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"2cb99be8-d2e3-90d9-9cf8-6ced4c9ae681\"\nlocal top_frame_name=\"P5 太阳射线 - 当前坦克职责\"\nlocal top_frame_stage=718.6\nlocal top_frame_end=727.2\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_solarRay()\n    if not top_begin(\"P5 太阳射线\",8500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    if mine~=2 and mine~=3 then\n        if top_emit(\"人群南侧集合\",{x=100,z=106.5},1700) then top_runtime.used=true end\n        return\n    end\n    local boss=top_casts({[33196]=true,[33197]=true})[1]\n    if boss then\n        local c=boss.castinginfo\n        top_runtime.solarTarget=c.channeltargetid\n        top_runtime.solarHeading=boss.pos.h\n    end\n    if not top_runtime.solarTarget then top_wait(\"太阳射线目标未就绪\") return end\n    if not top_runtime.solarPoints then\n        local targetIndex=party[2].id==top_runtime.solarTarget and 2 or party[3].id==top_runtime.solarTarget and 3\n        if not targetIndex then top_wait(\"太阳射线点名不属于双T\") return end\n        local other=targetIndex==2 and 3 or 2\n        local side=party[other].pos.x<100 and -1 or 1\n        top_runtime.solarPoints={[targetIndex]={x=100,z=94},[other]={x=100+side*6.5,z=100}}\n    end\n    if top_emit(party[mine].id==top_runtime.solarTarget and \"首发死刑北侧\" or \"副侧准备接第二发\",top_runtime.solarPoints[mine],top_runtime.guideLifetime) then top_runtime.used=true end\nend\ntop_solarRay()\n",
				executeType = 2,
				mechanicTime = 723.6,
				name = "P5 太阳射线 - 当前坦克职责",
				timeRange = true,
				timelineIndex = 127,
				timerEndOffset = 3.6,
				timerStartOffset = -5,
				uuid = "2cb99be8-d2e3-90d9-9cf8-6ced4c9ae681",
				version = 2.1,
			},
		},
	},
	[130] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "b95cf6ce-f0ab-47f3-a34e-bfa122cebd3b",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.P51YunHandPos={}\ndata.P51YunHandSeen={}\ndata.topGuideDelta={}\ndata.P51YunLinkPosType=nil\nself.used=true\n",
							name = "动态指路",
							uuid = "83efbe78-c1af-56cc-84c8-8cb32c75d26c",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 740,
				name = "P5 一运 - 手数据初始化",
				timeRange = true,
				timelineIndex = 130,
				timerEndOffset = 4,
				timerStartOffset = 1,
				uuid = "716537d6-db74-934a-a459-d82649141eb0",
				version = 2.1,
			},
		},
	},
	[131] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "9d5f4123-bd84-c1c8-bce0-d443d1652969",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				execute = "local trState = data.MuAiGuideTopQueue_eafeacd2_eafeacd2\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_eafeacd2_eafeacd2 = trState\nend\ntrState.lastTimer = trTime\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<744 then return end\nif timer>=758 then data.MuAiGuideTopQueue_eafeacd2_eafeacd2 = nil; self.used = true;return end\nif trState.halfArrowAttempt and TimeSince(trState.halfArrowAttempt)<150 then return end\ntrState.halfArrowAttempt=Now()\nlocal me=TensorCore.mGetPlayer()\nif not me then return end\nlocal blue\nfor _,t in pairs(Argus.getTethersOnEnt(me.id) or {}) do\n    local value\n    if t.type==201 or t.type==225 then value=true\n    elseif t.type==200 or t.type==224 then value=false end\n    if value~=nil then\n        if blue~=nil and blue~=value then return end\n        blue=value\n    end\nend\nif blue==nil then\n    if TensorCore.hasBuff(me,3504) then blue=true\n    elseif TensorCore.hasBuff(me,3503) then blue=false end\nend\nif blue==nil then return end\nlocal wantedContent=blue and 7636 or 7695\nlocal wantedModel=blue and 14669 or 15724\nfor _,ent in pairs(TensorCore.entityList(\"contentid=\"..wantedContent) or {}) do\n    if ent.pos and Argus.isEntityVisible(ent) and Argus.getEntityModel(ent)==wantedModel then\n        local heading=TensorCore.getHeadingToTarget({x=100,y=0,z=100},ent.pos)\n        -- Restore the original centre arrow, color, dimensions and overlay style.\n        -- This is a half-arena orientation cue, not a second movement destination.\n        local color=blue and 0x80FFFF00 or 0x8000FF00\n        TensorCore.getStaticDrawer(color,1):addTimedArrow((758-timer)*1000,\n            100,0,100,heading,10,1,1.5,1.5,0,true)\n        d(\"[MuAI TOP] P5 一运\"..(blue and \"蓝线\" or \"绿线\")..\"半场箭头已提交\")\n        data.MuAiGuideTopQueue_eafeacd2_eafeacd2 = nil; self.used = true\n        return\n    end\nend\n",
				executeType = 2,
				mechanicTime = 743,
				name = "P5 一运 - 蓝绿半场箭头",
				timeRange = true,
				timelineIndex = 131,
				timerEndOffset = 15,
				timerOffset = 1,
				timerStartOffset = 1,
				uuid = "eafeacd2-cde5-aca0-9c8e-3b456594b7e2",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<745 or timer>=763.6 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"dcdf2107-232d-7df8-9e62-0400913fe2d9\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"dcdf2107-232d-7df8-9e62-0400913fe2d9\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] P5_1运转转引导数据采集 等待: \"..reason);state.wait=reason end\nend\nlocal player=TensorCore.mGetPlayer()\nif not player then wait(\"本人实体暂不可用\");return end\n-- The user's marks are authoritative, including after the fists have spawned.\nlocal role=({[6]=1,[7]=2,[1]=3,[2]=3,[3]=4,[4]=4})[player.marker]\nif player.marker==0 then\n    local partnerID\n    for _,tether in pairs(Argus.getTethersOnEnt(player.id) or {}) do\n        if tether.type==201 or tether.type==225 then\n            if partnerID and partnerID~=tether.partnerid then wait(\"蓝线搭档冲突\");return end\n            partnerID=tether.partnerid\n        end\n    end\n    local partner=partnerID and TensorCore.mGetEntity(partnerID)\n    role=partner and ({[6]=1,[7]=2})[partner.marker]\nend\nif not role then wait(\"本人蓝绿分工或搭档标记未齐\");return end\nif state.role==role then state.done=true;return end\nlocal C2OmegaHeading\nfor _, ent in pairs(TensorCore.entityList(\"contentid=7695\")) do\n    if Argus.isEntityVisible(ent) then\n        -- 记录场中到蟑螂方向\n        C2OmegaHeading = TensorCore.getHeadingToTarget({ x = 100, y = 0, z = 100 }, ent.pos)\n        break\n    end\nend\n\nif not C2OmegaHeading then wait(\"一运蟑螂方位未就绪\");return end\ndata.P51YunLinkPosType=role\n\ndata.P51YunConnanL = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading + (math.pi / 2), 2.3)\ndata.P51YunConnanR = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading - (math.pi / 2), 2.3)\ndata.P51YunCannonTvL = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading + (math.pi / 2), 4.3)\ndata.P51YunCannonTvR = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading - (math.pi / 2), 4.3)\n\ndata.P51YunDamageUpPosTvL = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 },\n    C2OmegaHeading + (math.pi * 155 / 180), 14)\ndata.P51YunDamageUpPosTvR = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 },\n    C2OmegaHeading - (math.pi * 155 / 180), 14)\ndata.P51YunDamageUpPosL = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 },\n    C2OmegaHeading + (math.pi * 175 / 180), 14)\ndata.P51YunDamageUpPosR = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 },\n    C2OmegaHeading - (math.pi * 175 / 180), 14)\n\nif data.P51YunLinkPosType == 1 then -- 蓝1组上下分散位置\n    data.P51YunLinkEndPos1 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading + (math.pi / 2),\n        3.5)\n    data.P51YunLinkEndPos2 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading - (math.pi / 2),\n        3.5)\nelseif data.P51YunLinkPosType == 2 then -- 蓝2组引导位置\n    data.P51YunLinkEndPos1 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading + (math.pi * 3 / 4),\n        14)\n    data.P51YunLinkEndPos2 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading - (math.pi * 3 / 4),\n        14)\nelseif data.P51YunLinkPosType == 3 then -- 绿12引导最终位置\n    data.P51YunLinkEndPos1 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading + (math.pi / 2), 14)\n    data.P51YunLinkEndPos2 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading - (math.pi / 2), 14)\nelseif data.P51YunLinkPosType == 4 then -- 绿34引导最终位置\n    data.P51YunLinkEndPos1 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading + (math.pi / 4), 14)\n    data.P51YunLinkEndPos2 = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, C2OmegaHeading - (math.pi / 4), 14)\nend\nstate.role=role\nstate.done=true\n",
				executeType = 2,
				mechanicTime = 743,
				name = "P5_1运转转引导数据采集",
				timeRange = true,
				timelineIndex = 131,
				timerEndOffset = 20.6,
				timerOffset = 2,
				timerStartOffset = 2,
				uuid = "dcdf2107-232d-7df8-9e62-0400913fe2d9",
				version = 2.1,
			},
		},
	},
	[132] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trQueue = data.MuAiGuideTopQueue_732a0a98_52b41ef8\nif not trQueue then trQueue = {}; data.MuAiGuideTopQueue_732a0a98_52b41ef8 = trQueue end\nlocal trKey = tostring(eventArgs.entityID) .. \":\" .. tostring(eventArgs.markerID) .. \":\" .. tostring(eventArgs.entityID2)\nlocal trState = trQueue[trKey]\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    trQueue[trKey] = trState\nend\ntrState.lastTimer = trTime\nlocal timer=TensorReactions_CurrentTimer\ntrState.waitAt=trState.waitAt or Now()\nlocal function wait(reason)\n    if trState.waitReason~=reason then d(\"[MuAI TOP] 转转手点名等待: \"..reason);trState.waitReason=reason end\n    if TimeSince(trState.waitAt)>=4000 or timer>=763.6 then\n        d(\"[MuAI TOP] 转转手点名未完成: \"..reason);trQueue[trKey] = nil; self.used = true\n    end\nend\nlocal me=TensorCore.mGetPlayer()\nlocal delta=data.topGuideDelta\nlocal role=data.P51YunLinkPosType\nif not me or not me.pos or not role then wait(\"本人分工未就绪\");return end\nif role==1 then trQueue[trKey] = nil; self.used = true;return end\nlocal a,b=data.P51YunLinkEndPos1,data.P51YunLinkEndPos2\nif not a or not b then wait(\"转转后分工点未就绪\");return end\nlocal function distance(p,q)return (p.x-q.x)^2+(p.z-q.z)^2 end\nlocal endpoint=distance(me.pos,a)<distance(me.pos,b) and a or b\nlocal arms,seen={},{}\nfor _,cid in ipairs({7637,7638}) do\n    for _,ent in pairs(TensorCore.entityList(\"contentid=\"..cid) or {}) do\n        if ent.id and ent.pos and not seen[ent.id] then arms[#arms+1]=ent;seen[ent.id]=true end\n    end\nend\nif #arms~=6 then wait(\"当前六只手实体未齐\");return end\ntable.sort(arms,function(x,y)\n    local dx,dy=distance(x.pos,endpoint),distance(y.pos,endpoint)\n    return dx==dy and x.id<y.id or dx<dy\nend)\n-- Only this one marker event writes the local result; unrelated instances finish.\nif arms[1].id~=eventArgs.entityID then trQueue[trKey] = nil; self.used = true;return end\nlocal arm=TensorCore.mGetEntity(eventArgs.entityID)\nif not arm or not arm.pos or type(arm.pos.h)~=\"number\" then wait(\"本人手臂方位暂不可用\");return end\nlocal heading=arm.pos.h+(eventArgs.markerID==156 and -1 or 1)*math.pi*2/5\nlocal p=TensorCore.getPosInDirection(arm.pos,heading,3.5)\ndelta=delta or {};data.topGuideDelta=delta\nlocal old=delta.hand\nif old and old.id==arm.id and old.marker==eventArgs.markerID then trQueue[trKey] = nil; self.used = true;return end\ndelta.hand={id=arm.id,marker=eventArgs.markerID,role=role,point={x=p.x,z=p.z},\n    endPoint={x=endpoint.x,z=endpoint.z},observed=timer}\nif data.DrawAllPos then MuAiGuide.DrawCircleFloor(p.x,p.z,math.max(1,(768.9-timer)*1000),1) end\nd(string.format(\"[MuAI TOP] 本人转转手已确认: id=%d marker=%d role=%d -> %.3f,%.3f\",arm.id,eventArgs.markerID,role,p.x,p.z))\ntrQueue[trKey] = nil; self.used = true\n",
							conditions = 
							{
								
								{
									"20781a97-b24d-e42b-b366-6dfeb58c8d9c",
									true,
								},
								
								{
									"ce4ce1ab-261b-a0a3-9675-137976e38d48",
									true,
								},
							},
							gVar = "ACR_RikuMNK2_CD",
							name = "本人指路输入",
							uuid = "52b41ef8-0594-bada-985d-b76f266274d5",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgType = 3,
							eventMarkerID = 156,
							markerIDList = 
							{
								156,
								157,
							},
							name = "顺逆时针点名",
							uuid = "20781a97-b24d-e42b-b366-6dfeb58c8d9c",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return eventArgs.entityContentID==7637 or eventArgs.entityContentID==7638",
							dequeueIfLuaFalse = true,
							eventArgType = 2,
							eventMarkerID = 157,
							name = "一运左右手",
							uuid = "ce4ce1ab-261b-a0a3-9675-137976e38d48",
							version = 5,
						},
					},
				},
				eventType = 4,
				loop = true,
				mechanicTime = 750.2,
				name = "p5_1转转手引导点",
				timeRange = true,
				timelineIndex = 132,
				timerEndOffset = 15,
				timerStartOffset = 5,
				uuid = "732a0a98-3da3-7f2f-b96d-3e340d6f7e76",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "3210dfe4-0c8c-e7b0-a5a5-29488eceda26",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<749.2 or top_timer>=763.3000000000001 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"67280101-c333-4a65-8c8f-6f61278eed7a\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"67280101-c333-4a65-8c8f-6f61278eed7a\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.assignmentVersion~=2 then\n    -- Retain this pull's observed spawn snapshots, discard the old distance-based plan.\n    top_runtime.assignmentVersion=2\n    top_runtime.used,top_runtime.fistPlan=nil,nil\nend\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"67280101-c333-4a65-8c8f-6f61278eed7a\"\nlocal top_frame_name=\"P5 一运 - 拳头异色配对\"\nlocal top_frame_stage=749.2\nlocal top_frame_end=763.3000000000001\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_match(players,points)\n    local n=#players\n    if n~=#points or n>8 then return nil end\n    local cost,depth,previous,column={[0]=0},{[0]=0},{},{}\n    for mask=0,2^n-1 do\n        if cost[mask] then\n            local row=depth[mask]+1\n            if row<=n then\n                for col=1,n do\n                    local bit=2^(col-1)\n                    if math.floor(mask/bit)%2==0 then\n                        local nextMask=mask+bit\n                        local value=cost[mask]+top_dist(players[row].pos,points[col].pos)\n                        if not cost[nextMask] or value<cost[nextMask] then\n                            cost[nextMask],depth[nextMask],previous[nextMask],column[nextMask]=value,row,mask,col\n                        end\n                    end\n                end\n            end\n        end\n    end\n    local result,mask={},2^n-1\n    if cost[mask]==nil then return nil end\n    for row=n,1,-1 do result[row]=column[mask];mask=previous[mask] end\n    return result\nend\nlocal function top_angle(p, c)\n    c = c or {x=100,z=100}\n    return math.atan2(p.x-c.x,c.z-p.z) % (2*pi)\nend\nlocal function top_tether(e,t)\n    pulseTethers=pulseTethers or {}\n    local lines=pulseTethers[e.id]\n    if not lines then lines=Argus.getTethersOnEnt(e.id) or {};pulseTethers[e.id]=lines end\n    for _,v in pairs(lines) do\n        if v.type==t then return v end\n    end\nend\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_deltaFists()\n    if not top_begin(\"P5 一运拳头换位\",14000) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    if not top_runtime.fistPlan then\n        local fists=top_runtime.fistSnapshot\n        if not fists then\n            fists={}\n            for _,e in pairs(TensorCore.entityList(\"\") or {}) do\n                if (e.contentid==7696 or e.contentid==7697) and e.pos and Argus.isEntityVisible(e)\n                    and top_dist(e.pos,{x=100,z=100})>25 then\n                    fists[#fists+1]={id=e.id,contentid=e.contentid,pos=top_copy(e.pos)}\n                end\n            end\n            if #fists==8 then\n                table.sort(fists,function(a,b) return a.id<b.id end)\n                top_runtime.fistSnapshot=fists\n            end\n        end\n        if #fists>0 and not top_runtime.fistPlayers then\n            top_runtime.fistPlayers={}\n            for i,e in ipairs(party) do top_runtime.fistPlayers[i]={id=e.id,pos=top_copy(e.pos)} end\n        end\n        if #fists~=8 then top_wait(\"八个不同拳头未齐\") return end\n        local assignment=top_runtime.fistAssignment or top_match(top_runtime.fistPlayers,fists)\n        if not assignment then top_wait(\"拳头与八人的唯一匹配未就绪\") return end\n        top_runtime.fistAssignment=assignment\n        local beetle\n        for _,e in pairs(TensorCore.entityList(\"contentid=7695\") or {}) do\n            if e.pos and Argus.isEntityVisible(e) then\n                if beetle then top_wait(\"一运蟑螂不唯一\") return end\n                beetle=e\n            end\n        end\n        if not beetle then top_wait(\"一运蟑螂方位未就绪\") return end\n        local a=top_angle(beetle.pos)\n        local groups={blue={inner={},outer={}},green={inner={},outer={}}}\n        local roleByMarker={[6]=1,[7]=2,[1]=3,[2]=3,[3]=4,[4]=4}\n        local pairFor={}\n        for i,e in ipairs(party) do\n            local tether=top_tether(e,201) or top_tether(e,200) or top_tether(e,225) or top_tether(e,224)\n            if not tether then top_wait(\"蓝绿线搭档未齐\") return end\n            local color=(tether.type==201 or tether.type==225) and \"blue\" or \"green\"\n            local role=roleByMarker[e.marker]\n            if not role and e.marker==0 and color==\"blue\" then\n                local partner=TensorCore.mGetEntity(tether.partnerid)\n                role=partner and ({[6]=1,[7]=2})[partner.marker]\n            end\n            if not role or (color==\"blue\")~=(role<=2) then\n                top_wait(\"蓝绿标记与连线分工尚未齐全\") return\n            end\n            -- Markers define the strategy: bind 1 / attack 1-2 inside,\n            -- bind 2 / attack 3-4 outside. Fist distances never override it.\n            pairFor[i]={color=color,inner=role==1 or role==3,role=role}\n        end\n        local plan={}\n        local roles={}\n        for i,e in ipairs(party) do\n            local color,inner=pairFor[i].color,pairFor[i].inner\n            roles[e.id]=pairFor[i].role\n            local captured=top_runtime.fistPlayers[i].pos\n            local side=sin(a+pi/2)*(captured.x-100)-cos(a+pi/2)*(captured.z-100)>0 and 1 or 2\n            local list=groups[color][inner and \"inner\" or \"outer\"]\n            if list[side] then top_wait(\"拳头内外组站位尚未分到两侧\") return end\n            list[side]=i\n            -- Fists spawn away from their players; their midpoint can be inside Optical Laser.\n            plan[i]={pos=top_copy(captured),color=fists[assignment[i]].contentid,swap=false}\n        end\n        for color,g in pairs(groups) do\n            if not g.inner[1] or not g.inner[2] or not g.outer[1] or not g.outer[2] then top_wait(\"蓝绿四组站位不完整\") return end\n            if plan[g.inner[1]].color==plan[g.outer[1]].color then\n                local x,y=g.outer[1],g.outer[2]\n                plan[x].pos,plan[y].pos=plan[y].pos,plan[x].pos\n                plan[x].swap,plan[y].swap=true,true\n            end\n            for side=1,2 do\n                local inside,outside=g.inner[side],g.outer[side]\n                local targetSide=plan[outside].swap and 3-side or side\n                if plan[g.inner[targetSide]].color==plan[outside].color then top_wait(\"拳头配色不能形成异色配对\") return end\n            end\n            local points={}\n            for side=1,2 do\n                local inside=g.inner[side]\n                local outside=g.outer[plan[g.outer[side]].swap and 3-side or side]\n                local x,y=plan[inside].pos,plan[outside].pos\n                local meeting={x=(x.x+y.x)/2,y=0,z=(x.z+y.z)/2}\n                -- The central laser is 16y wide. Keep the pair on its assigned half\n                -- with at least 1y centre clearance, without scanning AOE candidates.\n                local sideSign=color==\"green\" and 1 or -1\n                local nx,nz=sideSign*sin(a),-sideSign*cos(a)\n                local outward=(meeting.x-100)*nx+(meeting.z-100)*nz\n                if outward<9 then\n                    meeting.x,meeting.z=meeting.x+nx*(9-outward),meeting.z+nz*(9-outward)\n                end\n                points[inside],points[outside]=meeting,meeting\n            end\n            for i,p in pairs(points) do plan[i].pos=p end\n        end\n        data.topGuideDelta=data.topGuideDelta or {}\n        data.topGuideDelta.rolesByID=roles\n        data.P51YunLinkPosType=roles[party[mine].id]\n        top_runtime.fistPlan=plan\n        d(string.format(\"[MuAI TOP] P5 拳头固定分工 marker=%s role=%d\",tostring(party[mine].marker),roles[party[mine].id]))\n    end\n    local p=top_runtime.fistPlan[mine]\n    if top_emit(p.swap and \"同色拳头 - 外组换边\" or \"异色拳头 - 保持当前侧\",p.pos,top_runtime.guideLifetime) then top_runtime.used=true end\nend\ntop_deltaFists()\n",
				executeType = 2,
				mechanicTime = 750.2,
				name = "P5 一运 - 拳头异色配对",
				timeRange = true,
				timelineIndex = 132,
				timerEndOffset = 13.1,
				timerStartOffset = -1,
				uuid = "67280101-c333-4a65-8c8f-6f61278eed7a",
				version = 2.1,
			},
		},
	},
	[137] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<763.6 or timer>=768.9 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"403f7f6b-0252-dba5-9a19-7735b4839aa4\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"403f7f6b-0252-dba5-9a19-7735b4839aa4\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] P5_1运转转手指路 等待: \"..reason);state.wait=reason end\nend\nlocal top_frame_owner=\"403f7f6b-0252-dba5-9a19-7735b4839aa4\"\nlocal top_frame_name=\"P5_1运转转手指路\"\nlocal top_frame_stage=763.6000000476837\nlocal top_frame_end=768.9\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal player=TensorCore.mGetPlayer()\nlocal a,b=data.P51YunLinkEndPos1,data.P51YunLinkEndPos2\nlocal role=data.P51YunLinkPosType\nif not player or not player.pos or not a or not b or not role then wait(\"本人分工点未齐\");return end\nlocal drawTime=(768.9-timer)*1000\nlocal function distance(p,q)return (p.x-q.x)^2+(p.z-q.z)^2 end\nif role==1 then\n    data.P51YunLinkEndPos=distance(player.pos,a)<distance(player.pos,b) and a or b\n    top_direct(data.P51YunLinkEndPos.x,data.P51YunLinkEndPos.z,drawTime)\nelse\n    local hand=data.topGuideDelta and data.topGuideDelta.hand\n    if not hand or hand.role~=role or not hand.observed or hand.observed>timer or hand.observed<755.2 then\n        wait(\"本人手臂顺逆点名未确认\");return\n    end\n    data.P51YunLinkEndPos=hand.endPoint\n    top_direct(hand.point.x,hand.point.z,drawTime)\nend\nstate.done=true\n",
				executeType = 2,
				mechanicTime = 766.4,
				name = "P5_1运转转手指路",
				timeRange = true,
				timelineIndex = 137,
				timerEndOffset = 2.5,
				timerOffset = -2.7999999523163,
				timerStartOffset = -2.8,
				uuid = "403f7f6b-0252-dba5-9a19-7735b4839aa4",
				version = 2.1,
			},
			inheritedIndex = 1,
		},
	},
	[139] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<768.9 or timer>=773.6 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"1af832e3-59d5-1a0e-898a-569e9c312260\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"1af832e3-59d5-1a0e-898a-569e9c312260\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] P5_1运转转后指路 等待: \"..reason);state.wait=reason end\nend\nlocal top_frame_owner=\"1af832e3-59d5-1a0e-898a-569e9c312260\"\nlocal top_frame_name=\"P5_1运转转后指路\"\nlocal top_frame_stage=768.8999999523163\nlocal top_frame_end=773.6\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\n--[[\n    P5_1运转转后指路\n]]\nlocal drawTime = 4000\nlocal player = TensorCore.mGetPlayer()\nif not player or not data.P51YunLinkPosType or not data.P51YunLinkEndPos then wait(\"转转手分工点未齐\");return end\nif (data.P51YunLinkPosType==1 or data.P51YunLinkPosType==2) and not (TensorCore.isAnyEntityCasting(31638) or TensorCore.isAnyEntityCasting(31639)) then wait(\"电视左右读条未确认\");return end\n\nif data.P51YunLinkPosType == 1 or data.P51YunLinkPosType == 2 then\n    if TensorCore.hasBuff(player.id, 2534) then --如果有易伤 根据是否有小电视选择分散点\n        if TensorCore.hasBuff(player.id, 3452) or TensorCore.hasBuff(player.id, 3453) then\n            if TensorCore.isAnyEntityCasting(31639) then\n                top_direct(data.P51YunDamageUpPosTvR.x, data.P51YunDamageUpPosTvR.z, drawTime)\n            else\n                top_direct(data.P51YunDamageUpPosTvL.x, data.P51YunDamageUpPosTvL.z, drawTime)\n            end\n        else\n            if TensorCore.isAnyEntityCasting(31639) then\n                top_direct(data.P51YunDamageUpPosR.x, data.P51YunDamageUpPosR.z, drawTime)\n            else\n                top_direct(data.P51YunDamageUpPosL.x, data.P51YunDamageUpPosL.z, drawTime)\n            end\n        end\n    else\n        -- 没有易伤 根据是否有小电视判断 靠近场还是偏外\n        if TensorCore.hasBuff(player.id, 3452) or TensorCore.hasBuff(player.id, 3453) then\n            if TensorCore.isAnyEntityCasting(31639) then\n                top_direct(data.P51YunCannonTvR.x, data.P51YunCannonTvR.z, drawTime)\n            else\n                top_direct(data.P51YunCannonTvL.x, data.P51YunCannonTvL.z, drawTime)\n            end\n        else\n            if TensorCore.isAnyEntityCasting(31639) then\n                top_direct(data.P51YunConnanR.x, data.P51YunConnanR.z, drawTime)\n            else\n                top_direct(data.P51YunConnanL.x, data.P51YunConnanL.z, drawTime)\n            end\n        end\n    end\nelse\n    top_direct(data.P51YunLinkEndPos.x, data.P51YunLinkEndPos.z, drawTime)\nend\nstate.done=true\n",
				executeType = 2,
				mechanicTime = 771.1,
				name = "P5_1运转转后指路",
				timeRange = true,
				timelineIndex = 139,
				timerEndOffset = 2.5,
				timerOffset = -2.2000000476837,
				timerStartOffset = -2.2,
				uuid = "1af832e3-59d5-1a0e-898a-569e9c312260",
				version = 2.1,
			},
			inheritedIndex = 1,
		},
	},
	[144] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p5bossTVside = \"R\"\n-- SendTextCommand(\"/e BOSS R\")\n\ndata.p5TVbosshead = TensorCore.mGetEntity(eventArgs.entityID).pos.h\n-- SendTextCommand(\"/e TV boss Heading: \"..data.p5TVbosshead..\"\")\n\nself.used = true",
							conditions = 
							{
								
								{
									"f3f27aea-7922-069d-a372-a6928c62757f",
									true,
								},
							},
							endIfUsed = true,
							gVar = "ACR_RikuNIN3_CD",
							name = "R side",
							uuid = "51c05204-2631-6cc6-942f-d9cc943191e0",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p5bossTVside = \"L\"\n-- SendTextCommand(\"/e BOSS L\")\n\ndata.p5TVbosshead = TensorCore.mGetEntity(eventArgs.entityID).pos.h\n-- SendTextCommand(\"/e TV boss Heading: \"..data.p5TVbosshead..\"\")\n\nself.used = true",
							conditions = 
							{
								
								{
									"acf348df-0cca-8eb7-b6a6-75695ce806e5",
									true,
								},
							},
							endIfUsed = true,
							gVar = "ACR_RikuNIN3_CD",
							name = "L side",
							uuid = "0c184612-21e7-4515-972b-3bcea76653e4",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31638,
							name = "R",
							uuid = "f3f27aea-7922-069d-a372-a6928c62757f",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31639,
							name = "L",
							uuid = "acf348df-0cca-8eb7-b6a6-75695ce806e5",
							version = 5,
						},
					},
				},
				eventType = 3,
				mechanicTime = 773.6,
				name = "BOSS TV side get heading",
				timeRange = true,
				timelineIndex = 144,
				timerEndOffset = -3.5,
				timerStartOffset = -15,
				uuid = "0e216348-b65f-93d1-a046-c666a248d575",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local p5TVhead\n\nif data.p5bossTVside == data.p5myTVside then\n\t\tp5TVhead = data.p5TVbosshead + math.pi\nelseif data.p5bossTVside ~= data.p5myTVside then\n\t\tp5TVhead = data.p5TVbosshead\nend\n\n\nTensorCore.API.TensorACR.setLockFaceHeading(p5TVhead)\nTensorCore.API.TensorACR.toggleLockFace(true)\n\nself.used = true",
							conditions = 
							{
								
								{
									"f0d2d63a-2fc7-aa5c-a24b-8901c45d7505",
									true,
								},
								
								{
									"dbc081d0-ff5d-3eca-b09f-09c8f7b52eac",
									true,
								},
								
								{
									"65c9ec41-f809-091a-bac8-73aa4f0ee6a4",
									true,
								},
							},
							uuid = "59304e9f-7021-04f7-a426-b80ed792493e",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Party",
							channelCheckTimeRemain = 1.5,
							channelCheckType = 3,
							comparator = 2,
							conditionType = 5,
							partyTargetType = "Event Entity",
							uuid = "f0d2d63a-2fc7-aa5c-a24b-8901c45d7505",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Event",
							eventArgOptionType = 3,
							eventArgType = 2,
							spellIDList = 
							{
								31639,
								31638,
							},
							uuid = "dbc081d0-ff5d-3eca-b09f-09c8f7b52eac",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return data.p5bossTVside ~= nil and data.p5myTVside ~= nil and data.p5TVbosshead ~= nil",
							name = "p5 TV me",
							uuid = "65c9ec41-f809-091a-bac8-73aa4f0ee6a4",
							version = 5,
						},
					},
				},
				eventType = 3,
				mechanicTime = 773.6,
				name = "Lock Face",
				timeRange = true,
				timelineIndex = 144,
				timerEndOffset = 5,
				timerOffset = -3,
				timerStartOffset = -15,
				uuid = "62e02fbc-ae37-3b23-aacf-18cfd3d80f40",
				version = 2.1,
			},
			inheritedIndex = 2,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "TensorCore.API.TensorACR.toggleLockFace(false)\nself.used = true",
							conditions = 
							{
								
								{
									"f8b8eb36-675b-b833-8551-40bc360a68cf",
									true,
								},
							},
							gVar = "ACR_RikuMNK2_CD",
							name = "off",
							uuid = "9e2c54be-0bde-6201-8bfd-44bd08de14cd",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Misc",
							conditions = 
							{
								
								{
									"f8b8eb36-675b-b833-8551-40bc360a68cf",
									true,
								},
							},
							gVar = "ACR_RikuMNK2_CD",
							setTarget = true,
							targetType = "Enemy",
							uuid = "e0cf7073-748a-6819-91ef-f10a27688af5",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							buffCheckType = 6,
							buffID = 2534,
							buffIDList = 
							{
								3452,
								3453,
							},
							category = "Self",
							name = "TV done",
							uuid = "f8b8eb36-675b-b833-8551-40bc360a68cf",
							version = 5,
						},
					},
				},
				mechanicTime = 773.6,
				name = "Lock Face off",
				timeRange = true,
				timelineIndex = 144,
				timerEndOffset = 10,
				timerOffset = -2,
				timerStartOffset = -2,
				uuid = "b2b06b6a-e083-13d5-ba1d-32d87958dd6e",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p5myTVside = \"R\"\nself.used = true",
							conditions = 
							{
								
								{
									"d04f19d5-783b-6b08-a8fd-958c7a3e2289",
									true,
								},
							},
							endIfUsed = true,
							name = "R side",
							uuid = "a5f45a24-a190-40af-ab24-badc1fb9e63b",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.p5myTVside = \"L\"\nself.used = true",
							conditions = 
							{
								
								{
									"9d5c4d19-c3b8-cb66-a07c-6ae26c12f832",
									true,
								},
							},
							endIfUsed = true,
							name = "L side",
							uuid = "58706f67-db41-e572-90fc-39539f49bf4c",
							version = 2.2,
						},
						inheritedIndex = 2,
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							buffID = 3452,
							category = "Self",
							name = "R",
							uuid = "d04f19d5-783b-6b08-a8fd-958c7a3e2289",
							version = 5,
						},
					},
					
					{
						data = 
						{
							buffID = 3453,
							category = "Self",
							name = "L",
							uuid = "9d5c4d19-c3b8-cb66-a07c-6ae26c12f832",
							version = 5,
						},
					},
				},
				mechanicTime = 773.6,
				name = "my TV side",
				timeRange = true,
				timelineIndex = 144,
				timerEndOffset = -3.5,
				timerStartOffset = -15,
				uuid = "269cc560-b315-0ca4-8c4f-0db61b77ea77",
				version = 2.1,
			},
			inheritedIndex = 4,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local drawTime = 1500\nlocal omegePos\nfor _, ent in pairs(TensorCore.entityList(\"contentid=7636\")) do\n    if Argus.isEntityVisible(ent) then\n        omegePos = ent.pos\n        break\n    end\nend\nif TensorCore.isAnyEntityCasting(31638) then\n    TensorCore.getStaticDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 255 / 255, 0.5), 1)\n        :addTimedRect(drawTime, omegePos.x, omegePos.y, omegePos.z, 20, 80, omegePos.h - math.pi / 2, 0, false)\nelse\n    TensorCore.getStaticDrawer(GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 255 / 255, 0.5), 1)\n        :addTimedRect(drawTime, omegePos.x, omegePos.y, omegePos.z, 20, 80, omegePos.h + math.pi / 2, 0, false)\nend\nself.used = true",
							gVar = "ACR_RikuMNK2_CD",
							uuid = "39a5a23b-2c07-c6a9-abc1-040ddaa325c5",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 773.6,
				name = "p51绘制左右刀",
				timelineIndex = 144,
				timerOffset = -4,
				uuid = "53f5ad73-6344-9d30-9edc-10238346b51c",
				version = 2.1,
			},
		},
	},
	[149] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<777.4 or timer>=789.4 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"9f4cbe73-48db-c3bb-b57d-6b31a44613c2\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"9f4cbe73-48db-c3bb-b57d-6b31a44613c2\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] p5_1传指路 等待: \"..reason);state.wait=reason end\nend\nlocal top_frame_owner=\"9f4cbe73-48db-c3bb-b57d-6b31a44613c2\"\nlocal top_frame_name=\"p5_1传指路\"\nlocal top_frame_stage=777.4\nlocal top_frame_end=789.4\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal drawTime = 12000\nlocal omegePos\nfor _, ent in pairs(TensorCore.entityList(\"contentid=7695\")) do\n    if Argus.isEntityVisible(ent) then\n        omegePos = ent.pos\n        break\n    end\nend\n\nif not omegePos then wait(\"一传蟑螂方位暂不可用\");return end\nlocal omegeH = TensorCore.getHeadingToTarget(omegePos, { x = 100, y = 0, z = 100 })\nlocal markInfo = {}\nif TensorCore.isAnyEntityCasting(31636) then\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH + math.pi * 42 / 180, 1.3), type = 1 })  -- 攻击1\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH + math.pi * 16 / 180, 37.6), type = 2 }) -- 攻击2\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH + math.pi * 38 / 180, 14), type = 3 })   -- 攻击3\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH + math.pi * 64 / 180, 15.3), type = 4 }) -- 攻击4\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH + math.pi * 44 / 180, 27.5), type = 6 }) -- 锁链1\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH + math.pi * 18 / 180, 21), type = 7 })   -- 锁链2\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH + math.pi * 29 / 180, 34), type = 0 })   -- 闲人\nelseif TensorCore.isAnyEntityCasting(31637) then\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH - math.pi * 42 / 180, 1.3), type = 1 })  -- 攻击1\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH - math.pi * 16 / 180, 37.6), type = 2 }) -- 攻击2\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH - math.pi * 38 / 180, 14), type = 3 })   -- 攻击3\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH - math.pi * 64 / 180, 15.3), type = 4 }) -- 攻击4\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH - math.pi * 44 / 180, 27.5), type = 6 }) -- 锁链1\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH - math.pi * 18 / 180, 21), type = 7 })   -- 锁链2\n    table.insert(markInfo, { pos = TensorCore.getPosInDirection(omegePos, omegeH - math.pi * 29 / 180, 34), type = 0 })   -- 闲人\nend\nif #markInfo == 0 then\n    wait(\"一传回旋左右读条未确认\")\n    return\nend\n\nlocal player=TensorCore.mGetPlayer()\nlocal myMarker=player and player.marker\nif not ({[0]=true,[1]=true,[2]=true,[3]=true,[4]=true,[6]=true,[7]=true})[myMarker] then wait(\"一传本人标记暂不可用\");return end\n\nfor _, mkInfo in ipairs(markInfo) do\n    local maker = mkInfo.type\n    if maker == myMarker then -- 如果是自己，进行指路\n        top_direct(mkInfo.pos.x, mkInfo.pos.z, drawTime, 0.7)\n    end\n    if data.DrawAllPos then\n        if maker == 1 or maker == 2 then\n            MuAiGuide.DrawCircleFloor(mkInfo.pos.x, mkInfo.pos.z, drawTime, 1, 0, 255, 0)   -- 绿\n        elseif maker == 3 or maker == 4 then\n            MuAiGuide.DrawCircleFloor( mkInfo.pos.x, mkInfo.pos.z,drawTime, 1, 255, 0, 255) -- 紫\n        elseif maker == 6 then\n            MuAiGuide.DrawCircleFloor(mkInfo.pos.x, mkInfo.pos.z,drawTime, 1, 0, 255, 255) -- 蓝绿\n        elseif maker == 7 then\n            MuAiGuide.DrawCircleFloor(mkInfo.pos.x, mkInfo.pos.z, drawTime, 1, 255, 0, 0)   -- 红\n        elseif maker == 0 then\n            MuAiGuide.DrawCircleFloor(mkInfo.pos.x, mkInfo.pos.z, drawTime, 1, 255, 255, 0) --黄\n        end\n    end\nend\nstate.done=true",
				executeType = 2,
				mechanicTime = 786.4,
				name = "p5_1传指路",
				timeRange = true,
				timelineIndex = 149,
				timerEndOffset = 3,
				timerOffset = -9,
				timerStartOffset = -9,
				uuid = "9f4cbe73-48db-c3bb-b57d-6b31a44613c2",
				version = 2.1,
			},
			inheritedIndex = 1,
		},
	},
	[157] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "a52f5fcd-05ad-160e-9506-66dbefe5292b",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<800.2 or top_timer>=808.8000000000001 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"548841c1-ceb8-080f-af8d-973afdc7418f\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"548841c1-ceb8-080f-af8d-973afdc7418f\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"548841c1-ceb8-080f-af8d-973afdc7418f\"\nlocal top_frame_name=\"P5 太阳射线 - 当前坦克职责\"\nlocal top_frame_stage=800.2\nlocal top_frame_end=808.8000000000001\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_solarRay()\n    if not top_begin(\"P5 太阳射线\",8500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    if mine~=2 and mine~=3 then\n        if top_emit(\"人群南侧集合\",{x=100,z=106.5},1700) then top_runtime.used=true end\n        return\n    end\n    local boss=top_casts({[33196]=true,[33197]=true})[1]\n    if boss then\n        local c=boss.castinginfo\n        top_runtime.solarTarget=c.channeltargetid\n        top_runtime.solarHeading=boss.pos.h\n    end\n    if not top_runtime.solarTarget then top_wait(\"太阳射线目标未就绪\") return end\n    if not top_runtime.solarPoints then\n        local targetIndex=party[2].id==top_runtime.solarTarget and 2 or party[3].id==top_runtime.solarTarget and 3\n        if not targetIndex then top_wait(\"太阳射线点名不属于双T\") return end\n        local other=targetIndex==2 and 3 or 2\n        local side=party[other].pos.x<100 and -1 or 1\n        top_runtime.solarPoints={[targetIndex]={x=100,z=94},[other]={x=100+side*6.5,z=100}}\n    end\n    if top_emit(party[mine].id==top_runtime.solarTarget and \"首发死刑北侧\" or \"副侧准备接第二发\",top_runtime.solarPoints[mine],top_runtime.guideLifetime) then top_runtime.used=true end\nend\ntop_solarRay()\n",
				executeType = 2,
				mechanicTime = 805.2,
				name = "P5 太阳射线 - 当前坦克职责",
				timeRange = true,
				timelineIndex = 157,
				timerEndOffset = 3.6,
				timerStartOffset = -5,
				uuid = "548841c1-ceb8-080f-af8d-973afdc7418f",
				version = 2.1,
			},
		},
	},
	[166] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "for _, ent in pairs(TensorCore.entityList(\"contentid=12257\")) do\n    if Argus.isEntityVisible(ent) then\n\n        data.P52YunOmegaPos = ent.pos\n        break\n    end\nend\nself.used = true\n",
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "0a194d27-8fd7-1358-a492-eb69d33af398",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				mechanicTime = 844,
				name = "箭头欧米茄M并储存其坐标",
				timelineIndex = 166,
				timerOffset = -15,
				uuid = "cfd983a4-5b07-e52e-a3e8-1c756a859743",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local top_frame_owner=\"aeb4d547-3b3e-d37e-93fa-346a5fab12a6\"\nlocal top_frame_name=\"P5 斜米分散绘制\"\nlocal top_frame_stage=837\nlocal top_frame_end=1000000000\nlocal top_frame_until=\"sigmaSpread\"\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal drawTime = 7000\nlocal player = TensorCore.mGetPlayer()\nlocal midglitch = TensorCore.hasBuff(player, 3427)\nlocal c2mHeading = TensorCore.getHeadingToTarget({ x = 100, y = 0, z = 100 }, data.P52YunOmegaPos) -- 获取 中心到 M的方向向量\nlocal GetMarkerIndex = function(marker)\n    local index\n    if marker == nil or marker == 0 then\n        index = 0\n    elseif marker == 1 then -- 攻击1\n        index = 1\n    elseif marker == 2 then -- 攻击2\n        index = 2\n    elseif marker == 3 then -- 攻击3\n        index = 3\n    elseif marker == 4 then -- 攻击4\n        index = 4\n    elseif marker == 11\n        or marker == 12 then --方块/圆\n        index = 5\n    elseif marker == 8 then  -- 攻击2\n        index = 6\n    elseif marker == 7 then  -- 攻击3\n        index = 7\n    elseif marker == 6 then  -- 攻击4\n        index = 8\n    end\n    return index\nend\n\nlocal GetTargetPosByIndex = function(index, selfInx)\n    local targetPos\n    for i = 1, 8 do\n        local curHeading = c2mHeading + (2 * i - 1) * math.pi / 8\n        local distance\n        local isSpecial = false\n        if midglitch then\n            if i == 1 or i == 8 then -- 攻击1 锁链1\n                distance = 13;\n                isSpecial = true\n            else\n                distance = 12;\n            end\n        else\n            if i == 2 or i == 7 then -- 攻击2 锁链2\n                distance = 18.5;\n                isSpecial = true\n            else\n                distance = 19.5;\n            end\n        end\n        local pos = TensorCore.getPosInDirection({ x = 100, y = 0, z = 100 }, curHeading, distance)\n        if index > 0 and index == i then\n            targetPos = pos -- 记录当前坐标，用于处理无脑塔\n        end\n        if data.DrawAllPos and selfInx then\n            if isSpecial then\n                MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.7, 0, 255, 255)\n            else\n                MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.7, 0, 255, 0)\n            end\n        end\n    end\n    return targetPos\nend\n\n-- 获取当前自己的标记\nlocal targetIndex = GetMarkerIndex(player.marker)\ndata.P52YunStartPos = GetTargetPosByIndex(targetIndex, true)\nif data.P52YunStartPos ~= nil then\n    top_direct(data.P52YunStartPos.x, data.P52YunStartPos.z, drawTime)\nend\n\nif not midglitch then\n    local partner\n    local tethers = Argus.getTethersOnEnt(player.id)\n    if (table.valid(tethers)) then\n        for _, tether in pairs(tethers) do\n            if (tether.type == 222) then\n                partner = TensorCore.mGetEntity(tether.partnerid)\n                break\n            end\n        end\n        if partner ~= nil then\n            local pIndex = GetMarkerIndex(partner.marker)\n            data.P52YunPartnerStartPos = GetTargetPosByIndex(pIndex, false)\n        end\n    end\nend\nself.used = true\n",
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "91ccf005-393a-46f0-b1ca-59e576e6cf56",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				mechanicTime = 844,
				name = "P5 斜米分散绘制",
				timelineIndex = 166,
				timerOffset = -7,
				uuid = "aeb4d547-3b3e-d37e-93fa-346a5fab12a6",
				version = 2.1,
			},
			inheritedIndex = 2,
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "4ad09251-2b2f-04cf-afc0-9a136a24efff",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<819 or top_timer>=857 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"31979f6d-691e-1fc1-8695-9d12c7806586\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"31979f6d-691e-1fc1-8695-9d12c7806586\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    top_runtime.guideWait=reason\nend\nlocal function top_linePartner(me,state,kind)\n    if state.partnerID then return state.partnerID end\n    local partner\n    for source,lines in pairs(Argus.getCurrentTethers() or {}) do\n        for _,line in pairs(lines) do\n            if line.type==kind and (source==me.id or line.targetid==me.id) then\n                local id=source==me.id and line.targetid or source\n                if id and id~=me.id then\n                    if partner and partner~=id then return nil end\n                    partner=id\n                end\n            end\n        end\n    end\n    state.partnerID=partner\n    return partner\nend\nlocal function top_sigmaRectangle()\n    if not top_begin(\"P5 二运远近线距离\",36000) then return end\n    if not data.topGuideSigma then\n        data.topGuideSigma={}\n        data.P52YunStartPos,data.P52YunPartnerStartPos,data.P52YunOmegaPos=nil,nil,nil\n    end\n    local state=data.topGuideSigma\n    local me=TensorCore.mGetPlayer()\n    if not state or not me then top_wait(\"等待本轮初始化\") return end\n    if state.lineEnded then top_runtime.used=true return end\n    local near=TensorCore.getBuff(me,3427)\n    local far=TensorCore.getBuff(me,3428)\n    if not near and not far then top_wait(\"本人距离状态尚未出现\") return end\n    local partner=top_linePartner(me,state,222)\n    if not partner or not TensorCore.mGetEntity(partner) then top_wait(\"尚未取得本人连线两端\") return end\n    local life=math.floor(math.min((near or far).duration,858.7-TensorReactions_CurrentTimer)*1000)\n    if life<=0 then top_runtime.used=true return end\n    if state.rectID then top_runtime.used=true return end\n    local color=GUI:ColorConvertFloat4ToU32(1,105/255,180/255,0.35)\n    local drawer=Argus2.ShapeDrawer:new(color,nil,color,nil,0)\n    drawer:setGradient(1.5,0.05,4)\n    drawer:setHeightOffset(0.05)\n    local length=near and 20 or 35\n    local id=drawer:addTimedRectOnEnt(life,partner,length,1,me.id,0,true,false,true)\n    if not id then top_wait(\"距离矩形尚未取得绘图句柄\") return end\n    state.rectID=id\n    d(string.format(\"[MuAI TOP] %s %.1fm partner=%d lifetime=%dms\",top_runtime.guideName,length,partner,life))\n    top_runtime.used=true\nend\ntop_sigmaRectangle()\n",
				executeType = 2,
				mechanicTime = 844,
				name = "P5 二运 - 击退踩塔初始化",
				timeRange = true,
				timelineIndex = 166,
				timerEndOffset = 13,
				timerStartOffset = -25,
				uuid = "31979f6d-691e-1fc1-8695-9d12c7806586",
				version = 2.1,
			},
		},
	},
	[173] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<844.9 or top_timer>=858.5 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"9eb8b4fe-c64a-cdbc-a36d-e80c3c630a31\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"9eb8b4fe-c64a-cdbc-a36d-e80c3c630a31\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"9eb8b4fe-c64a-cdbc-a36d-e80c3c630a31\"\nlocal top_frame_name=\"P5_2运踩塔\"\nlocal top_frame_stage=844.9\nlocal top_frame_end=858.5\nlocal top_frame_after=\"sigmaSpread\"\nlocal top_frame_until=\"sigmaTower\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function top_angle(p, c)\n    c = c or {x=100,z=100}\n    return math.atan2(p.x-c.x,c.z-p.z) % (2*pi)\nend\nlocal function top_markSigmaTower(state,own)\n    if state.towerMark then return end\n    local life=math.floor((856.4-TensorReactions_CurrentTimer)*1000)\n    if life<=0 then return end\n    local color=GUI:ColorConvertFloat4ToU32(0.15,1,0.35,0.55)\n    local drawer=TensorCore.getStaticFlatDrawer(color,2,nil,0)\n    state.towerMark=drawer:addTimedCircle(life,own.pos.x,(own.pos.y or 0)+0.05,own.pos.z,3,0,false,true)\n    if state.towerMark then\n        d(string.format(\"[MuAI TOP] 本人%d人塔 -> %.2f,%.2f\",own.count,own.pos.x,own.pos.z))\n    end\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_sigmaTowers()\n    if not top_begin(\"P5 二运击退踩塔\",13800) then return end\n    local me=TensorCore.mGetPlayer()\n    if not me then top_wait(\"本人实体未就绪\") return end\n    local state=data.topGuideSigma\n    if not state then top_wait(\"二运击退命中接收未初始化\") return end\n    if state.towerHit then top_runtime.used=true return end\n    if not top_runtime.sigmaPlan then\n        local start=state.spread or data.P52YunStartPos\n        if not start then top_wait(\"缺波动炮分散实测位置及预定起点\") return end\n        local towers,capacity={},0\n        for _,e in pairs(TensorCore.entityList(\"\") or {}) do\n            local count=e.contentid==2013245 and 1 or e.contentid==2013246 and 2 or nil\n            if count and e.pos then\n                towers[#towers+1]={pos=top_copy(e.pos),count=count,id=e.id};capacity=capacity+count\n            end\n        end\n        if capacity~=8 then top_wait(\"二运全部八人塔容量未齐\") return end\n        local function target(start)\n            if not start or top_dist(start,{x=100,z=100})<1 then return nil end\n            local list={}\n            for _,t in ipairs(towers) do\n                local angle=abs(top_delta(top_angle(start),top_angle(t.pos)))\n                if angle>pi/72 and angle<pi/3 then list[#list+1]=t end\n            end\n            if #list==1 then return list[1] end\n            if #list==2 and list[1].count~=list[2].count then return list[1].count==2 and list[1] or list[2] end\n        end\n        local own=target(start)\n        if not own then top_wait(\"本人塔位候选不唯一\") return end\n        top_markSigmaTower(state,own)\n        local near,far=TensorCore.hasBuff(me,3427),TensorCore.hasBuff(me,3428)\n        if near==far then top_wait(\"二运远近线未就绪\") return end\n        local final=own.pos\n        if far then\n            local partner=target(state.partnerSpread or data.P52YunPartnerStartPos)\n            if not partner or partner.id==own.id then top_wait(\"远线搭档塔位未齐\") return end\n            final=TensorCore.getPosInDirection(partner.pos,TensorCore.getHeadingToTarget(partner.pos,own.pos),33.8)\n            if top_dist(final,own.pos)>3^2 then top_wait(\"远线延长落点超出本人塔\") return end\n        end\n        top_runtime.sigmaPlan={pre=top_point(top_angle(final),2),final=final,tower=own}\n    elseif not state.towerMark then\n        top_markSigmaTower(state,top_runtime.sigmaPlan.tower)\n    end\n    local hit=state.knockbackAt and TimeSince(state.knockbackAt)>=150\n    top_emit(hit and \"击退后进入本人塔\" or \"击退前中心偏位\",hit and top_runtime.sigmaPlan.final or top_runtime.sigmaPlan.pre,900)\nend\ntop_sigmaTowers()\n",
				executeType = 2,
				mechanicTime = 856.4,
				name = "P5_2运踩塔",
				timeRange = true,
				timelineIndex = 173,
				timerEndOffset = 2.1,
				timerOffset = -7,
				timerStartOffset = -11.5,
				uuid = "9eb8b4fe-c64a-cdbc-a36d-e80c3c630a31",
				version = 2.1,
			},
			inheritedIndex = 1,
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "afc73fe4-4e78-bf76-9177-95d2efcaca13",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if eventArgs.spellID==31604 then\nif data.topGuideSigma then data.topGuideSigma.spreadResolved=Now() end\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_angle(p, c)\n    c = c or {x=100,z=100}\n    return math.atan2(p.x-c.x,c.z-p.z) % (2*pi)\nend\nlocal function top_delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_linePartner(me,state,kind)\n    if state.partnerID then return state.partnerID end\n    local partner\n    for source,lines in pairs(Argus.getCurrentTethers() or {}) do\n        for _,line in pairs(lines) do\n            if line.type==kind and (source==me.id or line.targetid==me.id) then\n                local id=source==me.id and line.targetid or source\n                if id and id~=me.id then\n                    if partner and partner~=id then return nil end\n                    partner=id\n                end\n            end\n        end\n    end\n    state.partnerID=partner\n    return partner\nend\nlocal function top_sigmaSpreadSnapshot()\n    local s=data.topGuideSigma\n    local me=TensorCore.mGetPlayer()\n    if not s or not me then return end\n    local function sector(pos)\n        if not pos or top_dist(pos,{x=100,z=100})<8^2 then return end\n        local angle=top_angle(pos)\n        local axis=(math.floor(angle/(pi/4))+0.5)*pi/4\n        if abs(top_delta(angle,axis))<pi/16 then return top_point(axis,17) end\n    end\n    s.spread=s.spread or sector(me.pos)\n    local id=top_linePartner(me,s,222)\n    local partner=id and TensorCore.mGetEntity(id)\n    s.partnerSpread=s.partnerSpread or (partner and sector(partner.pos))\nend\ntop_sigmaSpreadSnapshot()\n\nelse\nlocal s=data.topGuideSigma\nif s then\n    if eventArgs.spellID==31534 then s.knockbackAt=s.knockbackAt or Now()\n    else\n        s.towerHit=true\n        if s.towerMark then Argus.deleteTimedShape(s.towerMark);s.towerMark=nil end\n        if s.rectID then Argus.deleteTimedShape(s.rectID);s.rectID=nil end\n        s.lineEnded=true\n    end\nend\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"0e59c0e8-ce2f-796d-9aea-a381c23c2226",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "44c2b529-2bb2-402e-b211-3f1fc2dfa164",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31604,
								31534,
								31492,
								31493,
							},
							uuid = "0e59c0e8-ce2f-796d-9aea-a381c23c2226",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 856.4,
				name = "P5 二运 - 击退与踩塔命中接收",
				timeRange = true,
				timelineIndex = 173,
				timerEndOffset = 2,
				timerStartOffset = -15,
				uuid = "13fd6db9-8c99-d197-a148-64f227180c60",
				version = 2.1,
			},
		},
	},
	[175] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trQueue = data.MuAiGuideTopQueue_df9f1f3a_dc6d6809\nif not trQueue then trQueue = {}; data.MuAiGuideTopQueue_df9f1f3a_dc6d6809 = trQueue end\nlocal trKey = tostring(eventArgs.entityID) .. \":\" .. tostring(eventArgs.markerID) .. \":\" .. tostring(eventArgs.entityID2)\nlocal trState = trQueue[trKey]\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    trQueue[trKey] = trState\nend\ntrState.lastTimer = trTime\nlocal top_frame_owner=\"df9f1f3a-3ef3-7349-ab8c-b624ed3a98bb\"\nlocal top_frame_name=\"P5_2运下半起跑点\"\nlocal top_frame_stage=853.7\nlocal top_frame_end=875.7\nlocal top_frame_until=\"sigmaBlades\"\nlocal top_frame_after=\"sigmaTower\"\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal timer=TensorReactions_CurrentTimer\nif timer>=873.7 then trQueue[trKey] = nil; self.used = true;return end\nlocal men=TensorCore.mGetEntity(eventArgs.entityID)\nif not trState.ring then\n    if not men or not men.pos or type(men.pos.h)~=\"number\" then\n        if not trState.waited then d(\"[MuAI TOP] 二运起跑点等待尾部组实体\");trState.waited=true end\n        return\n    end\n    trState.ring={x=men.pos.x,y=men.pos.y,z=men.pos.z,h=men.pos.h}\nend\nlocal menpos=trState.ring\ndata.P52YunClockRingPos=menpos\ndata.P52YunClock=eventArgs.markerID\nlocal sign=eventArgs.markerID==156 and 1 or -1\nlocal pos=TensorCore.getPosInDirection(menpos,menpos.h+sign*math.pi/8,19)\nlocal pos2=TensorCore.getPosInDirection(menpos,menpos.h-sign*7*math.pi/8,19)\nlocal player=TensorCore.mGetPlayer()\nlocal marker=player and player.marker\nlocal valid={[1]=true,[2]=true,[3]=true,[4]=true,[6]=true,[7]=true,[9]=true,[10]=true}\nif not valid[marker] then\n    if trState.waitMarker~=marker then d(\"[MuAI TOP] 二运起跑点等待本人标记\");trState.waitMarker=marker end\n    return\nend\nlocal p=(marker==1 or marker==9 or marker==10) and pos2 or pos\ndata.P52YunClockStartPos=p\ntop_direct(p.x,p.z,(875.7-timer)*1000)\nif data.DrawAllPos then\n    MuAiGuide.DrawCircleFloor(pos.x,pos.z,(873.7-timer)*1000)\n    MuAiGuide.DrawCircleFloor(pos2.x,pos2.z,(873.7-timer)*1000)\nend\ntrQueue[trKey] = nil; self.used = true\n",
							conditions = 
							{
								
								{
									"baad044e-42db-c2a3-905d-83cd59484cb0",
									true,
								},
								
								{
									"4a55dfa9-8121-035d-be1c-a739cf98e3d5",
									true,
								},
							},
							gVar = "ACR_TensorMagnum2_CD",
							name = "本人指路输入",
							uuid = "dc6d6809-3633-9a3e-a159-24115f771220",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgType = 3,
							eventMarkerID = 156,
							markerIDList = 
							{
								156,
								157,
							},
							name = "顺逆时针点名",
							uuid = "baad044e-42db-c2a3-905d-83cd59484cb0",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 2,
							eventEntityContentID = 7639,
							eventMarkerID = 157,
							name = "二运尾部组",
							uuid = "4a55dfa9-8121-035d-be1c-a739cf98e3d5",
							version = 5,
						},
					},
				},
				eventType = 4,
				mechanicTime = 873.7,
				name = "P5_2运下半起跑点",
				timeRange = true,
				timelineIndex = 175,
				timerEndOffset = 20,
				timerStartOffset = -20,
				uuid = "df9f1f3a-3ef3-7349-ab8c-b624ed3a98bb",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "915d6cd8-e7c9-4989-b946-9b3d59d3a4a1",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topSigmaBladesResolved=TensorReactions_CurrentTimer\nself.used=true",
							conditions = 
							{
								
								{
									"d8be3ed5-791b-aa8d-baa2-127736b4567d",
									true,
								},
							},
							name = "记录交接",
							uuid = "bded7dff-0723-303d-ad9e-437c1d9e779f",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "实际命中",
							spellIDList = 
							{
								31530,
								31531,
								31532,
								31533,
							},
							uuid = "d8be3ed5-791b-aa8d-baa2-127736b4567d",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 873.7,
				name = "P5 二运 - 双刀判定交接",
				timeRange = true,
				timelineIndex = 175,
				timerEndOffset = 5,
				timerStartOffset = -5,
				uuid = "2f431650-4a3c-3595-a238-991438a23f4f",
				version = 2.1,
			},
		},
	},
	[176] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<873.6 or timer>=883.6 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"ca07b0a1-3dc3-78a3-ba38-5dc659d284ac\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"ca07b0a1-3dc3-78a3-ba38-5dc659d284ac\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] P5_2传指路 等待: \"..reason);state.wait=reason end\nend\nlocal top_frame_owner=\"ca07b0a1-3dc3-78a3-ba38-5dc659d284ac\"\nlocal top_frame_name=\"P5_2传指路\"\nlocal top_frame_stage=873.6\nlocal top_frame_end=883.6\nlocal top_frame_after=\"sigmaBlades\"\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal markerPlayer=TensorCore.mGetPlayer()\nlocal marker=markerPlayer and markerPlayer.marker\nif not ({[1]=true,[2]=true,[3]=true,[4]=true,[6]=true,[7]=true,[9]=true,[10]=true})[marker] then\n    wait(\"本人传递标记未齐\");return\nend\nlocal drawTime = (883.6-timer)*1000\nlocal basePos = data.P52YunClockRingPos\nif not basePos or type(basePos.h)~=\"number\" or (data.P52YunClock~=156 and data.P52YunClock~=157) then wait(\"二运顺逆方向未确认\");return end\nlocal heading = basePos.h - math.pi\n-- 攻击12和锁链1，所有可能的位置\nlocal atk12L = TensorCore.getPosInDirection(basePos, heading - (math.pi / 2), 19)\nlocal atk12R = TensorCore.getPosInDirection(basePos, heading + (math.pi / 2), 19)\nlocal bind1L = TensorCore.getPosInDirection(basePos, heading - (math.pi / 2), 9.3)\nlocal bind1R = TensorCore.getPosInDirection(basePos, heading + (math.pi / 2), 9.3)\n\nlocal atk1\nlocal atk2\nlocal bind1\n\nif data.P52YunClock == 156 then\n    atk1 = atk12L\n    atk2 = atk12R\n    bind1 = bind1R\nelseif data.P52YunClock == 157 then\n    atk1 = atk12R\n    atk2 = atk12L\n    bind1 = bind1L\nend\n\n-- 禁止1\nlocal stop1 = TensorCore.getPosInDirection(basePos, heading + (math.pi / 4), 19)\n-- 禁止2\nlocal stop2 = TensorCore.getPosInDirection(basePos, heading - (math.pi / 4), 19)\n-- 锁链2\nlocal bind2 = TensorCore.getPosInDirection(basePos, heading + (math.pi * 7 / 8), 19)\n-- 攻击3\nlocal atk3 = TensorCore.getPosInDirection(basePos, heading - (math.pi * 19 / 20), 12)\n-- 攻击4\nlocal atk4 = TensorCore.getPosInDirection(basePos, heading - (math.pi * 11 / 12), 19)\n\nlocal allPos = {}\ntable.insert(allPos, { pos = atk1, type = 1 })\ntable.insert(allPos, { pos = atk2, type = 1 })\ntable.insert(allPos, { pos = atk3, type = 1 })\ntable.insert(allPos, { pos = atk4, type = 1 })\ntable.insert(allPos, { pos = bind1, type = 2 })\ntable.insert(allPos, { pos = bind2, type = 2 })\ntable.insert(allPos, { pos = stop1, type = 3 })\ntable.insert(allPos, { pos = stop2, type = 3 })\n\n-- 获取当前的标点\nlocal myMarker = TensorCore.mGetPlayer().marker\nlocal myIndex\nif myMarker == 1 then      --攻击1\n    myIndex = 1\nelseif myMarker == 2 then  -- 攻击2\n    myIndex = 2\nelseif myMarker == 3 then  -- 攻击3\n    myIndex = 3\nelseif myMarker == 4 then  -- 攻击4\n    myIndex = 4\nelseif myMarker == 6 then  -- 锁链1\n    myIndex = 5\nelseif myMarker == 7 then  -- 锁链2\n    myIndex = 6\nelseif myMarker == 9 then  -- 禁止1\n    myIndex = 7\nelseif myMarker == 10 then -- 禁止2\n    myIndex = 8\nend\nfor i = 1, #allPos do\n    local pos = allPos[i].pos\n    if i == myIndex then\n        top_direct(pos.x, pos.z, drawTime)\n    end\n    if data.DrawAllPos then\n        local type = allPos[i].type\n        if type == 1 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 255, 0)\n        elseif type == 2 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 0, 255)\n        elseif type == 3 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 0, 0)\n        end\n    end\nend\nstate.done=true",
				executeType = 2,
				mechanicTime = 880.6,
				name = "P5_2传指路",
				timeRange = true,
				timelineIndex = 176,
				timerEndOffset = 3,
				timerOffset = -7,
				timerStartOffset = -7,
				uuid = "ca07b0a1-3dc3-78a3-ba38-5dc659d284ac",
				version = 2.1,
			},
		},
	},
	[185] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "8b74a1fa-bf70-0f6b-94a8-1a92f8eec3eb",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<889.3 or top_timer>=897.9 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"3228a24d-156d-b3ec-9a5a-c367f800049b\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"3228a24d-156d-b3ec-9a5a-c367f800049b\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"3228a24d-156d-b3ec-9a5a-c367f800049b\"\nlocal top_frame_name=\"P5 太阳射线 - 当前坦克职责\"\nlocal top_frame_stage=889.3\nlocal top_frame_end=897.9\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_solarRay()\n    if not top_begin(\"P5 太阳射线\",8500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    if mine~=2 and mine~=3 then\n        if top_emit(\"人群南侧集合\",{x=100,z=106.5},1700) then top_runtime.used=true end\n        return\n    end\n    local boss=top_casts({[33196]=true,[33197]=true})[1]\n    if boss then\n        local c=boss.castinginfo\n        top_runtime.solarTarget=c.channeltargetid\n        top_runtime.solarHeading=boss.pos.h\n    end\n    if not top_runtime.solarTarget then top_wait(\"太阳射线目标未就绪\") return end\n    if not top_runtime.solarPoints then\n        local targetIndex=party[2].id==top_runtime.solarTarget and 2 or party[3].id==top_runtime.solarTarget and 3\n        if not targetIndex then top_wait(\"太阳射线点名不属于双T\") return end\n        local other=targetIndex==2 and 3 or 2\n        local side=party[other].pos.x<100 and -1 or 1\n        top_runtime.solarPoints={[targetIndex]={x=100,z=94},[other]={x=100+side*6.5,z=100}}\n    end\n    if top_emit(party[mine].id==top_runtime.solarTarget and \"首发死刑北侧\" or \"副侧准备接第二发\",top_runtime.solarPoints[mine],top_runtime.guideLifetime) then top_runtime.used=true end\nend\ntop_solarRay()\n",
				executeType = 2,
				mechanicTime = 894.3,
				name = "P5 太阳射线 - 当前坦克职责",
				timeRange = true,
				timelineIndex = 185,
				timerEndOffset = 3.6,
				timerStartOffset = -5,
				uuid = "3228a24d-156d-b3ec-9a5a-c367f800049b",
				version = 2.1,
			},
		},
	},
	[189] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "-- 左右 => 前后 的情况\nlocal alpha = 0.4     -- 透明度\nlocal drawer = Argus2.ShapeDrawer:new(\n    (GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 255 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 255 / 255, 0 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, 0.85)),\n    1\n)\n\nlocal ent = TensorCore.mGetEntity(eventArgs.entityID)\ndrawer:addTimedCone(8500, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h + math.pi / 2, 0, true)\ndrawer:addTimedCone(8500, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h - math.pi / 2, 0, true)\ndrawer:addTimedCone(4000, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h, 8500, true)\ndrawer:addTimedCone(4000, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h + math.pi, 8500, true)\n\nself.used = true",
							conditions = 
							{
								
								{
									"e2e7ea69-74c3-5fa7-8323-d6e1d280d707",
									true,
								},
							},
							name = "左/右",
							uuid = "9f91a30c-937a-f573-93af-a7de61705be4",
							version = 2.2,
						},
					},
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "-- 前后 => 左右 的情况\nlocal alpha = 0.4     -- 透明度\nlocal drawer = Argus2.ShapeDrawer:new(\n    (GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 255 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 255 / 255, 0 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, 0.85)),\n    1\n)\n\nlocal ent = TensorCore.mGetEntity(eventArgs.entityID)\ndrawer:addTimedCone(8500, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h, 0, true)\ndrawer:addTimedCone(8500, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h + math.pi, 0, true)\ndrawer:addTimedCone(4000, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h + math.pi / 2, 8500, true)\ndrawer:addTimedCone(4000, ent.pos.x, ent.pos.y, ent.pos.z, 30, 130 / 180 * math.pi, ent.pos.h - math.pi / 2, 8500, true)\n\nself.used = true",
							conditions = 
							{
								
								{
									"daf7d11d-ad23-a9dd-9991-9a8accdd9e89",
									true,
								},
							},
							name = "前/后",
							uuid = "28014e9c-69b5-cc17-a02c-aa5e52311cfb",
							version = 2.2,
						},
						inheritedIndex = 2,
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31644,
							eventSpellName = "-1",
							name = "sides",
							uuid = "e2e7ea69-74c3-5fa7-8323-d6e1d280d707",
							version = 5,
						},
					},
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31643,
							eventSpellName = "-1",
							name = "front back",
							uuid = "daf7d11d-ad23-a9dd-9991-9a8accdd9e89",
							version = 5,
						},
					},
				},
				eventType = 3,
				mechanicTime = 927.8,
				name = "P5_3运绘制波动炮",
				timeRange = true,
				timelineIndex = 189,
				timerStartOffset = -20,
				uuid = "62e6d5a9-64d0-00fe-a44a-3639ee241e7e",
				version = 2.1,
			},
			inheritedIndex = 1,
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<867.8 or top_timer>=987.8 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"4e028bc4-a550-70e9-be0b-7c95e6c1f606\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"4e028bc4-a550-70e9-be0b-7c95e6c1f606\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nif not (data.p5trio3startdraw ~= nil and data.p5trio3startdraw == true) then return end\nif not top_runtime.drawer then\nlocal alpha = 0.4\nlocal drawer = Argus2.ShapeDrawer:new(\n    (GUI:ColorConvertFloat4ToU32(0 / 255, 255 / 255, 255 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 255 / 255, 0 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, alpha)),\n    (GUI:ColorConvertFloat4ToU32(255 / 255, 0 / 255, 0 / 255, 0.85)),\n    1\n)\n\n    top_runtime.drawer=drawer\nend\nlocal drawer=top_runtime.drawer\nif data.p5trio3maleID == nil then\n    data.p5trio3maleID = {}\nend\nif data.p5trio3femaleID == nil then\n    data.p5trio3femaleID = {}\nend\n\nfor k, v in pairs(TensorCore.entityList(\"alive,contentid=12257\")) do\n    if Argus.getEntityModel(v) == 15721 then\n        --male\n        if Argus.isEntityVisible(v) then\n            local id, flag = Argus.getEntityTransforms(v.id)\n            if flag == 16 then\n                --circle\n                if not table.contains(data.p5trio3maleID, v.id) then\n                    d('钢铁')\n                    if table.size(data.p5trio3maleID) < 1 then\n                        drawer:addTimedCircle(12500, v.pos.x, v.pos.y, v.pos.z, 10, 0, true)\n                    else\n                        drawer:addTimedCircle(4000, v.pos.x, v.pos.y, v.pos.z, 10, 8500, true)\n                    end\n                    table.insert(data.p5trio3maleID, v.id)\n                end\n            elseif flag == 49 then\n                --donut\n                if not table.contains(data.p5trio3maleID, v.id) then\n                    d('月环')\n                    if table.size(data.p5trio3maleID) < 1 then\n                        drawer:addTimedDonut(12500, v.pos.x, v.pos.y, v.pos.z, 10, 50, 0, true)\n                    else\n                        drawer:addTimedDonut(4000, v.pos.x, v.pos.y, v.pos.z, 10, 50, 8500, true)\n                    end\n                    table.insert(data.p5trio3maleID, v.id)\n                end\n            end\n        end\n    end\nend\n\nfor k, v in pairs(TensorCore.entityList(\"alive,contentid=12258\")) do\n    if Argus.getEntityModel(v) == 15722 then\n        --female\n        if Argus.isEntityVisible(v) then\n            local id, flag = Argus.getEntityTransforms(v.id)\n            if flag == 16 then\n                --cross\n                if not table.contains(data.p5trio3femaleID, v.id) then\n                    d('十字')\n                    if table.size(data.p5trio3femaleID) < 1 then\n                        drawer:addTimedCross(12500, v.pos.x, v.pos.y, v.pos.z, 50, 10, v.pos.h, 0, true)\n                    else\n                        drawer:addTimedCross(4000, v.pos.x, v.pos.y, v.pos.z, 50, 10, v.pos.h, 8500, true)\n                    end\n                    table.insert(data.p5trio3femaleID, v.id)\n                end\n            elseif flag == 49 then\n                --in\n                if not table.contains(data.p5trio3femaleID, v.id) then\n                    d('脚刀')\n                    local left = TensorCore.getPosInDirection(v.pos, v.pos.h + math.pi / 2, 4)\n                    local right = TensorCore.getPosInDirection(v.pos, v.pos.h - math.pi / 2, 4)\n                    if table.size(data.p5trio3femaleID) < 1 then\n                        drawer:addTimedRect(12500, left.x, left.y, left.z, 20, 60, v.pos.h + math.pi / 2, 0, true)\n                        drawer:addTimedRect(12500, right.x, right.y, right.z, 20, 60, v.pos.h - math.pi / 2, 0, true)\n                    else\n                        drawer:addTimedRect(4000, left.x, left.y, left.z, 20, 60, v.pos.h + math.pi / 2, 8500, true)\n                        drawer:addTimedRect(4000, right.x, right.y, right.z, 20, 60, v.pos.h - math.pi / 2, 8500, true)\n                    end\n                    table.insert(data.p5trio3femaleID, v.id)\n                end\n            end\n        end\n    end\nend\nif table.size(data.p5trio3femaleID) + table.size(data.p5trio3maleID) == 4 then\n    top_runtime.used = true\nend",
				executeType = 2,
				mechanicTime = 927.8,
				name = "P5_3运绘制男女",
				timeRange = true,
				timelineIndex = 189,
				timerEndOffset = 60,
				timerStartOffset = -60,
				uuid = "4e028bc4-a550-70e9-be0b-7c95e6c1f606",
				version = 2.1,
			},
			inheritedIndex = 2,
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "b95dc69a-3f33-2f87-b148-2831a2c2445a",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<908.8 or top_timer>=933.9 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"b47b16f9-fce5-64a5-a7ed-28366076a0e8\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"b47b16f9-fce5-64a5-a7ed-28366076a0e8\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"b47b16f9-fce5-64a5-a7ed-28366076a0e8\"\nlocal top_frame_name=\"P5 三运 - 两组男女安全区\"\nlocal top_frame_stage=908.8\nlocal top_frame_end=933.9\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_omegaDodge()\n    if not top_begin(\"P5 三运男女组合\",25500) then return end\n    local me=MuAiGuide.GetPlayer()\n    if not me then top_wait(\"本人实体未就绪\") return end\n    top_runtime.pairs=top_runtime.pairs or {}\n    top_runtime.seenClones=top_runtime.seenClones or {}\n    local newM,newF={},{}\n    if #top_runtime.pairs<2 then\n    for _,e in pairs(TensorCore.entityList(\"\") or {}) do\n        if (e.contentid==12257 or e.contentid==12258) and e.pos and Argus.isEntityVisible(e) and not top_runtime.seenClones[e.id] then\n            local _,flag=Argus.getEntityTransforms(e.id)\n            if flag==16 or flag==49 then\n                local list=e.contentid==12257 and newM or newF\n                list[#list+1]={e=e,flag=flag}\n            end\n        end\n    end\n    if #newM==1 and #newF==1 then\n        top_runtime.pairs[#top_runtime.pairs+1]={male=newM[1],female=newF[1]}\n        top_runtime.seenClones[newM[1].e.id],top_runtime.seenClones[newF[1].e.id]=true,true\n    end\n    end\n    local hits=data.topGuideOmega\n    if not hits then top_wait(\"三运组合命中接收未初始化\") return end\n    if hits.step>=2 then top_runtime.used=true return end\n    local wave=(hits.step>=1 and TimeSince(hits.lastHit)>=250) and 2 or 1\n    -- A late callback may see all four clones together. Actor IDs do not give\n    -- pair order. Only the actually casting pair can recover this late entry.\n    if not top_runtime.pairs[wave] then\n        local male,female\n        for _,e in ipairs(top_casts({[31525]=true,[31526]=true,[31530]=true,[31533]=true})) do\n            if e.contentid==12257 then\n                if male then male=false;break end\n                local c=e.castinginfo\n                local donut=c.castingid==31525 or c.channelingid==31525\n                male={e=e,flag=donut and 49 or 16}\n            elseif e.contentid==12258 then\n                if female then female=false;break end\n                local c=e.castinginfo\n                local feet=c.castingid==31530 or c.channelingid==31530\n                female={e=e,flag=feet and 49 or 16}\n            end\n        end\n        if male and female then\n            top_runtime.pairs[wave]={male=male,female=female}\n            top_runtime.seenClones[male.e.id],top_runtime.seenClones[female.e.id]=true,true\n        end\n    end\n    if not top_runtime.waveCast then\n        top_runtime.waveCast,top_runtime.waveHeading=hits.waveCast,hits.waveHeading\n        local casts=top_casts({[31643]=true,[31644]=true})\n        if not top_runtime.waveCast and #casts==1 then\n            local c=casts[1].castinginfo\n            top_runtime.waveCast=(c.castingid==31643 or c.castingid==31644) and c.castingid or c.channelingid\n            top_runtime.waveHeading=casts[1].pos.h\n            top_runtime.waveEnd=Now()+math.max(0,(c.casttime-c.channeltime)*1000)+1100\n        end\n    end\n    if not top_runtime.waveCast or #top_runtime.pairs==0 then top_wait(\"男女首组和波动炮方向未齐\") return end\n    local pair=top_runtime.pairs[wave]\n    if not pair then top_wait(\"第二组男女未就绪\") return end\n    local m,f=pair.male.e,pair.female.e\n    local mh,fh=pair.male.flag,pair.female.flag\n    local heading=top_runtime.waveHeading+((top_runtime.waveCast==31644) and pi/2 or 0)+(wave==2 and pi/2 or 0)\n    if not pair.point then\n        local mx,mz,fx,fz,face=m.pos.x,m.pos.z,f.pos.x,f.pos.z,f.pos.h\n        local failed=pair.noSafe\n        if not failed or failed.mx~=mx or failed.mz~=mz or failed.fx~=fx or failed.fz~=fz\n            or failed.face~=face or failed.mh~=mh or failed.fh~=fh or failed.heading~=heading then\n            if not top_runtime.omegaDirections then\n                local directions={}\n                for deg=0,355,5 do\n                    local a=deg*pi/180\n                    directions[#directions+1]={sin(a),cos(a)}\n                end\n                top_runtime.omegaDirections=directions\n            end\n            local fs,fc,hs,hc=sin(face),cos(face),sin(heading),cos(heading)\n            local cone=cos(pi/3+0.035)\n            local bestX,bestZ,score\n            for r=4,19,0.5 do\n                for _,direction in ipairs(top_runtime.omegaDirections) do\n                    local x,z=100+direction[1]*r,100-direction[2]*r\n                    local dm=(x-mx)^2+(z-mz)^2\n                    local maleOK=not ((mh==16 and dm<10.4^2) or (mh==49 and dm>9.6^2))\n                    if maleOK then\n                        local dx,dz=x-fx,z-fz\n                        local forward,lateral=dx*fs+dz*fc,dx*fc-dz*fs\n                        local femaleOK=not ((fh==16 and (abs(forward)<5.4 or abs(lateral)<5.4)) or (fh==49 and abs(lateral)>3.6))\n                        local dx2,dz2=x-100,z-100\n                        local waveOK=abs(dx2*hs+dz2*hc)<sqrt(dx2*dx2+dz2*dz2)*cone\n                        if femaleOK and waveOK then\n                            local value=(x-me.pos.x)^2+(z-me.pos.z)^2+r*0.2\n                            if not score or value<score then bestX,bestZ,score=x,z,value end\n                        end\n                    end\n                end\n            end\n            pair.point=bestX and {x=bestX,y=0,z=bestZ} or nil\n            pair.noSafe=not pair.point and {mx=mx,mz=mz,fx=fx,fz=fz,face=face,mh=mh,fh=fh,heading=heading} or nil\n        end\n    end\n    if not pair.point then top_wait(\"组合安全区尚无足够余量\") return end\n    local key=\"第\"..wave..\"组安全区\"\n    if top_runtime.guideKey~=key or top_runtime.guideWait then top_emit(key,pair.point,1400) end\nend\ntop_omegaDodge()\n",
				executeType = 2,
				mechanicTime = 927.8,
				name = "P5 三运 - 两组男女安全区",
				timeRange = true,
				timelineIndex = 189,
				timerEndOffset = 6.1,
				timerStartOffset = -19,
				uuid = "b47b16f9-fce5-64a5-a7ed-28366076a0e8",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideOmega={step=0}\nself.used=true\n",
							name = "动态指路",
							uuid = "b143546d-6f5e-0be6-9d6f-00b6018ac2b1",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 927.8,
				name = "P5 三运 - 组合命中初始化",
				timeRange = true,
				timelineIndex = 189,
				timerEndOffset = -20,
				timerStartOffset = -22,
				uuid = "b02662f6-278f-9181-95f7-5b5d49d99da7",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideOmega\nif s and (not s.lastHit or TimeSince(s.lastHit)>1500) then\n    s.step=s.step+1;s.lastHit=Now()\n    d(\"[MuAI TOP] P5三运组合命中波次=\"..s.step)\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"6d437462-974a-ab92-bd6a-53c373e96e2a",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "9aae7538-badf-ec68-a9a2-2b67bb0daa30",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31609,
							},
							uuid = "6d437462-974a-ab92-bd6a-53c373e96e2a",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 927.8,
				name = "P5 三运 - 波动炮命中接收",
				timeRange = true,
				timelineIndex = 189,
				timerEndOffset = 6,
				timerStartOffset = -3,
				uuid = "4dc99710-9f4d-62c7-9edf-c918ed6580ab",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideOmega\nlocal e=TensorCore.mGetEntity(eventArgs.entityID)\nif s and e and e.pos then s.waveCast=eventArgs.spellID;s.waveHeading=e.pos.h end\nself.used=true\n",
							conditions = 
							{
								
								{
									"9c7b5ce9-2c63-ac94-95f5-60d3a8ead954",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "f0c6fa0a-8fb6-c37a-88e2-67882c579189",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31643,
								31644,
							},
							uuid = "9c7b5ce9-2c63-ac94-95f5-60d3a8ead954",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 3,
				loop = true,
				mechanicTime = 927.8,
				name = "P5 三运 - 波动炮方向接收",
				timeRange = true,
				timelineIndex = 189,
				timerEndOffset = -1,
				timerStartOffset = -20,
				uuid = "01309264-77da-ecf3-b93d-557f56763c7f",
				version = 2.1,
			},
		},
	},
	[195] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<937.4 or timer>=947.9 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"187f183e-cd19-404c-80b8-6fbaa8267b2a\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"187f183e-cd19-404c-80b8-6fbaa8267b2a\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] P5_3传指路 等待: \"..reason);state.wait=reason end\nend\nlocal top_frame_owner=\"187f183e-cd19-404c-80b8-6fbaa8267b2a\"\nlocal top_frame_name=\"P5_3传指路\"\nlocal top_frame_stage=937.4\nlocal top_frame_end=947.9\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal markerPlayer=TensorCore.mGetPlayer()\nlocal marker=markerPlayer and markerPlayer.marker\nif not ({[1]=true,[2]=true,[3]=true,[4]=true,[6]=true,[7]=true,[9]=true,[10]=true})[marker] then\n    wait(\"本人传递标记未齐\");return\nend\nlocal drawTime = (947.9-timer)*1000\nlocal basePos = { x = 100, y = 0, z = 100 }\nif not (TensorCore.isAnyEntityCasting(31638) or TensorCore.isAnyEntityCasting(31639)) then wait(\"三运电视左右读条未确认\");return end\nlocal TvHeading\nif TensorCore.isAnyEntityCasting(31638) then --右刀读条\n    TvHeading = TensorCore.getHeadingToTarget({ x = 100, y = 0, z = 100 }, { x = 120, y = 0, z = 100 })\nelse                                         -- 没有就是左刀\n    TvHeading = TensorCore.getHeadingToTarget({ x = 100, y = 0, z = 100 }, { x = 80, y = 0, z = 100 })\nend\n\n-- 攻击1\nlocal atk1 = TensorCore.getPosInDirection(basePos, TvHeading + (math.pi / 2 + math.pi / 72), 19.5)\n-- 攻击2\nlocal atk2 = TensorCore.getPosInDirection(basePos, TvHeading - (math.pi / 2 + math.pi / 72), 19.5)\n-- 锁链1\nlocal bind1 = TensorCore.getPosInDirection(basePos, TvHeading + (math.pi / 2 + math.pi / 72), 9.5)\n-- 禁止1\nlocal stop1 = TensorCore.getPosInDirection(basePos, TvHeading + (math.pi / 4), 14)\n-- 禁止2\nlocal stop2 = TensorCore.getPosInDirection(basePos, TvHeading - (math.pi / 4), 14)\n-- 锁链2\nlocal bind2 = TensorCore.getPosInDirection(basePos, TvHeading + (math.pi * 7 / 8), 19.5)\n-- 攻击3\nlocal atk3 = TensorCore.getPosInDirection(basePos, TvHeading - (math.pi * 19 / 20), 12)\n-- 攻击4\nlocal atk4 = TensorCore.getPosInDirection(basePos, TvHeading - (math.pi * 11 / 12), 19.5)\n\nlocal allPos = {}\ntable.insert(allPos, { pos = atk1, type = 1 })\ntable.insert(allPos, { pos = atk2, type = 1 })\ntable.insert(allPos, { pos = atk3, type = 1 })\ntable.insert(allPos, { pos = atk4, type = 1 })\ntable.insert(allPos, { pos = bind1, type = 2 })\ntable.insert(allPos, { pos = bind2, type = 2 })\ntable.insert(allPos, { pos = stop1, type = 3 })\ntable.insert(allPos, { pos = stop2, type = 3 })\n\n-- 获取当前的标点\nlocal myMarker = TensorCore.mGetPlayer().marker\nlocal myIndex\nif myMarker == 1 then --攻击1\n    myIndex = 1\nelseif myMarker == 2 then -- 攻击2\n    myIndex = 2\nelseif myMarker == 3 then -- 攻击3\n    myIndex = 3\nelseif myMarker == 4 then -- 攻击4\n    myIndex = 4\nelseif myMarker == 6 then -- 锁链1\n    myIndex = 5\nelseif myMarker == 7 then -- 锁链2\n    myIndex = 6\nelseif myMarker == 9 then -- 禁止1\n    myIndex = 7\nelseif myMarker == 10 then -- 禁止2\n    myIndex = 8\nend\n\nfor i = 1, #allPos do\n    local pos = allPos[i].pos\n    if i == myIndex then\n        top_direct(pos.x, pos.z, drawTime)\n    end\n    if data.DrawAllPos then\n        local type = allPos[i].type\n        local color\n        if type == 1 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 255, 0)\n        elseif type == 2 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 0, 255)\n        elseif type == 3 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 0, 0)\n        end\n    end\nend\nstate.done=true",
				executeType = 2,
				mechanicTime = 946.4,
				name = "P5_3传指路",
				timeRange = true,
				timelineIndex = 195,
				timerEndOffset = 1.5,
				timerOffset = -9,
				timerStartOffset = -9,
				uuid = "187f183e-cd19-404c-80b8-6fbaa8267b2a",
				version = 2.1,
			},
		},
	},
	[199] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<952.6 or timer>=965.9 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"bd3e2615-9435-837d-b48a-939b0d21fe4e\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"bd3e2615-9435-837d-b48a-939b0d21fe4e\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] P5_4传指路 等待: \"..reason);state.wait=reason end\nend\nlocal top_frame_owner=\"bd3e2615-9435-837d-b48a-939b0d21fe4e\"\nlocal top_frame_name=\"P5_4传指路\"\nlocal top_frame_stage=952.6\nlocal top_frame_end=965.9\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal markerPlayer=TensorCore.mGetPlayer()\nlocal marker=markerPlayer and markerPlayer.marker\nif not ({[1]=true,[2]=true,[3]=true,[4]=true,[6]=true,[7]=true,[9]=true,[10]=true})[marker] then\n    wait(\"本人传递标记未齐\");return\nend\nlocal drawTime = (965.9-timer)*1000\n\nlocal basePos = { x = 100, y = 0, z = 100 }\nlocal oemga\nfor _, ent in pairs(TensorCore.entityList(\"contentid=7695\")) do\n    if Argus.isEntityVisible(ent) then\n\n        oemga = ent.pos\n        break\n    end\nend\nif not oemga then wait(\"四传蟑螂方位暂不可用\");return end\nlocal heading = TensorCore.getHeadingToTarget(basePos, oemga)\n-- 攻击1\nlocal atk1 = TensorCore.getPosInDirection(basePos, heading + (math.pi / 2), 19.5)\n-- 攻击2\nlocal atk2 = TensorCore.getPosInDirection(basePos, heading - (math.pi / 2), 19.5)\n-- 锁链1\nlocal bind1 = TensorCore.getPosInDirection(basePos, heading + (math.pi / 2), 9.3)\n-- 禁止1\nlocal stop1 = TensorCore.getPosInDirection(basePos, heading + (math.pi / 5), 19.5)\n-- 禁止2\nlocal stop2 = TensorCore.getPosInDirection(basePos, heading - (math.pi / 5), 19.5)\n-- 锁链2\nlocal bind2 = TensorCore.getPosInDirection(basePos, heading + (math.pi * 7 / 8), 19.5)\n-- 攻击3\nlocal atk3 = TensorCore.getPosInDirection(basePos, heading - (math.pi * 19 / 20), 12)\n-- 攻击4\nlocal atk4 = TensorCore.getPosInDirection(basePos, heading - (math.pi * 11 / 12), 19.5)\n\nlocal allPos = {}\ntable.insert(allPos, { pos = atk1, type = 1 })\ntable.insert(allPos, { pos = atk2, type = 1 })\ntable.insert(allPos, { pos = atk3, type = 1 })\ntable.insert(allPos, { pos = atk4, type = 1 })\ntable.insert(allPos, { pos = bind1, type = 2 })\ntable.insert(allPos, { pos = bind2, type = 2 })\ntable.insert(allPos, { pos = stop1, type = 3 })\ntable.insert(allPos, { pos = stop2, type = 3 })\n\n-- 获取当前的标点\nlocal myMarker = TensorCore.mGetPlayer().marker\nlocal myIndex\nif myMarker == 1 then --攻击1\n    myIndex = 1\nelseif myMarker == 2 then -- 攻击2\n    myIndex = 2\nelseif myMarker == 3 then -- 攻击3\n    myIndex = 3\nelseif myMarker == 4 then -- 攻击4\n    myIndex = 4\nelseif myMarker == 6 then -- 锁链1\n    myIndex = 5\nelseif myMarker == 7 then -- 锁链2\n    myIndex = 6\nelseif myMarker == 9 then -- 禁止1\n    myIndex = 7\nelseif myMarker == 10 then -- 禁止2\n    myIndex = 8\nend\n\nfor i = 1, #allPos do\n    local pos = allPos[i].pos\n    if i == myIndex then\n        top_direct(pos.x, pos.z, drawTime)\n    end\n    if data.DrawAllPos then\n        local type = allPos[i].type\n        if type == 1 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 255, 0)\n        elseif type == 2 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 0, 255)\n        elseif type == 3 then\n            MuAiGuide.DrawCircleFloor(pos.x, pos.z, drawTime, 0.8, 255, 0, 0)\n        end\n    end\nend\nstate.done=true",
				executeType = 2,
				mechanicTime = 961.6,
				name = "P5_4传指路",
				timeRange = true,
				timelineIndex = 199,
				timerEndOffset = 4.3,
				timerOffset = -9,
				timerStartOffset = -9,
				uuid = "bd3e2615-9435-837d-b48a-939b0d21fe4e",
				version = 2.1,
			},
		},
	},
	[207] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "fc7ee72f-0596-fe15-a9a0-6b201d2a082b",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<971.8 or top_timer>=980.4 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"98d5b18d-7f7a-25a6-a07f-d10b0dce3f0d\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"98d5b18d-7f7a-25a6-a07f-d10b0dce3f0d\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"98d5b18d-7f7a-25a6-a07f-d10b0dce3f0d\"\nlocal top_frame_name=\"P5 太阳射线 - 当前坦克职责\"\nlocal top_frame_stage=971.8\nlocal top_frame_end=980.4\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_solarRay()\n    if not top_begin(\"P5 太阳射线\",8500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    if mine~=2 and mine~=3 then\n        if top_emit(\"人群南侧集合\",{x=100,z=106.5},1700) then top_runtime.used=true end\n        return\n    end\n    local boss=top_casts({[33196]=true,[33197]=true})[1]\n    if boss then\n        local c=boss.castinginfo\n        top_runtime.solarTarget=c.channeltargetid\n        top_runtime.solarHeading=boss.pos.h\n    end\n    if not top_runtime.solarTarget then top_wait(\"太阳射线目标未就绪\") return end\n    if not top_runtime.solarPoints then\n        local targetIndex=party[2].id==top_runtime.solarTarget and 2 or party[3].id==top_runtime.solarTarget and 3\n        if not targetIndex then top_wait(\"太阳射线点名不属于双T\") return end\n        local other=targetIndex==2 and 3 or 2\n        local side=party[other].pos.x<100 and -1 or 1\n        top_runtime.solarPoints={[targetIndex]={x=100,z=94},[other]={x=100+side*6.5,z=100}}\n    end\n    if top_emit(party[mine].id==top_runtime.solarTarget and \"首发死刑北侧\" or \"副侧准备接第二发\",top_runtime.solarPoints[mine],top_runtime.guideLifetime) then top_runtime.used=true end\nend\ntop_solarRay()\n",
				executeType = 2,
				mechanicTime = 976.8,
				name = "P5 太阳射线 - 当前坦克职责",
				timeRange = true,
				timelineIndex = 207,
				timerEndOffset = 3.6,
				timerStartOffset = -5,
				uuid = "98d5b18d-7f7a-25a6-a07f-d10b0dce3f0d",
				version = 2.1,
			},
		},
	},
	[214] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "c8fe45b3-b843-22e4-a0cc-19acfc67bd91",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if not MuAiGuide.DirectTo then return end\nif MuAiGuide.DirectTo(100,100,6000)==true then self.used=true end\n",
							name = "动态指路",
							uuid = "d98b929c-d164-68d6-964d-6f00d2e73ef4",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				enabled = false,
				mechanicTime = 1167.8,
				name = "P6 开场坦LB集合",
				timeRange = true,
				timelineIndex = 214,
				timerEndOffset = -0.1,
				timerStartOffset = -6,
				uuid = "aa91ec3c-afe4-8be1-8a85-b91016499004",
				version = 2.1,
			},
		},
	},
	[216] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "7b2a11c9-56d4-cd3c-8527-a4849d72c3b7",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1169.8 or top_timer>=1176.3999999999999 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"13b37c4a-e14b-b3dd-bcd4-80ddd10becfd\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"13b37c4a-e14b-b3dd-bcd4-80ddd10becfd\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"13b37c4a-e14b-b3dd-bcd4-80ddd10becfd\"\nlocal top_frame_name=\"P6 闪光风 - 双T近远点\"\nlocal top_frame_stage=1169.8\nlocal top_frame_end=1176.3999999999999\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_autoAttacks()\n    if not top_begin(\"P6 闪光风双目标\",6500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=12256\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15725 and Argus.isEntityVisible(e) then boss=e;break end\n    end\n    if not boss then top_wait(\"阿尔法欧米茄实体未就绪\") return end\n    local tank\n    if boss.targetid==party[2].id then tank=2 elseif boss.targetid==party[3].id then tank=3\n    else top_wait(\"BOSS当前仇恨目标不是已分配坦克\") return end\n    local p={x=100,z=106}\n    if mine==tank then p={x=100,z=92}\n    elseif mine==2 or mine==3 then p={x=100,z=119} end\n    top_emit(mine==tank and \"当前目标坦克近点\" or ((mine==2 or mine==3) and \"另一坦克最远点\" or \"人群避开双T\"),p,1500)\nend\ntop_autoAttacks()\n",
				executeType = 2,
				mechanicTime = 1172.8,
				name = "P6 闪光风 - 双T近远点",
				timeRange = true,
				timelineIndex = 216,
				timerEndOffset = 3.6,
				timerStartOffset = -3,
				uuid = "13b37c4a-e14b-b3dd-bcd4-80ddd10becfd",
				version = 2.1,
			},
		},
	},
	[219] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local arrowPos = TensorCore.mGetEntity(eventArgs.entityID).pos\nif data.P6FirstArrow == nil then  \n    local disSqrType = (arrowPos.x - 100) ^ 2 + (arrowPos.z - 100) ^ 2\n    local player = TensorCore.mGetPlayer()\n    local list\n    if disSqrType > 500 then\n        list = data.p6ArrowStayOut\n        data.P6FirstArrow = 1 --外\n    else\n        list = data.p6ArrowStayIn\n        data.P6FirstArrow = 2 --内\n    end\n    local index = 1\n    local minDisSqr = (player.pos.x - list[1].x) ^ 2 + (player.pos.z - list[1].z) ^ 2\n    -- 获取最近的点stay点\n    for i = 2, 4, 1 do\n        local curSqr = (player.pos.x - list[i].x) ^ 2 + (player.pos.z - list[i].z) ^ 2\n        if curSqr < minDisSqr then\n            index = i\n            minDisSqr = curSqr\n        end\n    end\n    data.P6FirstArrowIdx = index\n    MuAiGuide.DirectTo(list[index].x, list[index].z, 7000)\nend\nself.used = true\n",
							conditions = 
							{
								
								{
									"4b5958d8-2f4e-25c3-8d4a-dc9aef3d6e01",
									true,
								},
							},
							uuid = "9aa97312-8414-bbc4-aa1c-b477225b1c57",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31651,
							uuid = "4b5958d8-2f4e-25c3-8d4a-dc9aef3d6e01",
							version = 5,
						},
					},
				},
				enabled = false,
				eventType = 3,
				loop = true,
				mechanicTime = 1182.2,
				name = "宇宙天箭指路0",
				randomOffset = 20,
				timeRange = true,
				timelineIndex = 219,
				timerEndOffset = 20,
				timerOffset = -20,
				timerStartOffset = -20,
				uuid = "eefd2291-d1f4-9610-ac84-d4636a23088d",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if not data.P6ArrowFireInit then\n    data.p6ArrowStayOut = {}\n    data.p6ArrowStayIn = {}\n\n    data.P6OutA1 = {}\n    data.P6OutDpsA2 = {}\n    data.P6OutDpsA3 = {}\n    data.P6OutDpsA4 = {}\n\n    data.P6OutTHA2 = {}\n    data.P6OutTHA3 = {}\n    data.P6OutTHA4 = {}\n\n    data.P6InA1 = {}\n\n    data.P6InDpsA2 = {}\n    data.P6InDpsA3 = {}\n\n    data.P6InTHA2 = {}\n    data.P6InTHA3 = {}\n    data.P6InTHA4 = {}\n\n    local midPos = { x = 100, z = 100 }\n    local mid2A = TensorCore.getHeadingToTarget(midPos, { x = 100, y = 0, z = 80 })\n\n    for i = 1, 4, 1 do\n        local stayPosOut = TensorCore.getPosInDirection(midPos, mid2A - math.pi * (2 * i - 1) / 4, 12)\n        local stayPosIn = TensorCore.getPosInDirection(midPos, mid2A - math.pi * (2 * i - 1) / 4, 8)\n        table.insert(data.p6ArrowStayOut, stayPosOut)\n        table.insert(data.p6ArrowStayIn, stayPosIn)\n\n        local posA1Out = TensorCore.getPosInDirection(midPos, mid2A - math.pi * (2 * i - 1) / 4, 16)\n        local posA1In = TensorCore.getPosInDirection(midPos, mid2A - math.pi * (2 * i - 1) / 4, 5)\n        local posA2OutTh = TensorCore.getPosInDirection(midPos, mid2A - math.pi * (2 * i - 1) / 4 - math.pi / 15, 10.5)\n        local THEndLast2 = TensorCore.getPosInDirection(midPos, mid2A - math.pi * i / 2, 12.5)\n        local THEnd = TensorCore.getPosInDirection(midPos, mid2A - math.pi * i / 2, 8)\n\n        table.insert(data.P6OutA1, posA1Out)      -- 1穿外\n        -- DPS 路线\n        table.insert(data.P6OutDpsA2, stayPosOut) -- 3穿内\n        table.insert(data.P6OutDpsA3, posA1Out)   -- 4穿外\n        table.insert(data.P6OutDpsA4, stayPosOut) -- 5穿内\n        -- TH 路线\n        table.insert(data.P6OutTHA2, posA2OutTh)  -- 3穿内贴正点\n        table.insert(data.P6OutTHA3, THEndLast2)  -- 4穿正点\n        table.insert(data.P6OutTHA4, THEnd)       -- 5穿正点内\n\n        table.insert(data.P6InA1, posA1In)        -- 1穿内\n        -- DPS 路线\n        table.insert(data.P6InDpsA2, posA1Out)    -- 3穿外\n        table.insert(data.P6InDpsA3, stayPosOut)  -- 6穿内\n        -- TH 路线\n        table.insert(data.P6InTHA2, posA2OutTh)   -- 3穿外贴正点\n        table.insert(data.P6InTHA3, THEndLast2)   -- 5穿正点\n        table.insert(data.P6InTHA4, THEnd)        -- 6穿正点内\n    end\n\n    data.P6ArrowFireInit = true\nend\nself.used = true\n",
							uuid = "adcd9a90-ed6b-7a36-82e2-4a1c2ca8b7eb",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1182.2,
				name = "天箭点初始化",
				timelineIndex = 219,
				timerOffset = -15,
				uuid = "14418b80-6270-ea55-8393-26afa1467db9",
				version = 2.1,
			},
			inheritedIndex = 2,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    1地火，内穿 外穿外\n]]\nlocal p\nif data.P6FirstArrow == 1 then\n    p = data.P6OutA1[data.P6FirstArrowIdx]\nelseif data.P6FirstArrow == 2 then\n    p = data.P6InA1[data.P6FirstArrowIdx]\nend\nMuAiGuide.DirectTo(p.x, p.z, 2000)\nself.used = true\n",
							uuid = "b737fe7a-5425-8ae6-890d-c8af2cd54861",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1182.2,
				name = "宇宙天箭指路1",
				timelineIndex = 219,
				timerOffset = -0.69999998807907,
				uuid = "bed02b24-68ac-e807-ba9e-eba74079af06",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    6地火，\n    1.外地火：不动\n    2.内地火：D穿内TN穿正点\n]]\nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    -- 啥都不做\nelseif data.P6FirstArrow == 2 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6InDpsA3[data.P6FirstArrowIdx] --穿进去\n    else\n        p = data.P6InTHA4[data.P6FirstArrowIdx] -- 穿END\n    end\n    MuAiGuide.DirectTo(p.x, p.z, 2000)\nend\nself.used = true\n",
							uuid = "02ccf6c4-073a-1293-96c5-a29923b0c6b4",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1182.2,
				name = "宇宙天箭指路6",
				timelineIndex = 219,
				timerOffset = 9.3000001907349,
				uuid = "3895475c-e49a-1c8b-8396-650b5be4c056",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1182.2,
				name = "宇宙天箭指路2（占位）",
				timelineIndex = 219,
				timerOffset = 2,
				uuid = "42698f9a-92cb-0e26-a665-a207c12e8bdb",
				version = 2.1,
			},
			inheritedIndex = 5,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    3地火\n        1.外地火穿内\n        2.内地火穿外\n]] \nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6OutDpsA2[data.P6FirstArrowIdx] -- 穿内\n    else\n        p = data.P6OutTHA2[data.P6FirstArrowIdx] -- 穿内贴正点\n    end\nelseif data.P6FirstArrow == 2 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6InDpsA2[data.P6FirstArrowIdx] -- 穿外\n    else\n        p = data.P6InTHA2[data.P6FirstArrowIdx] -- 穿外贴正点\n    end\nend\nMuAiGuide.DirectTo(p.x, p.z, 2000)\nself.used = true\n",
							uuid = "b737fe7a-5425-8ae6-890d-c8af2cd54861",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1182.2,
				name = "宇宙天箭指路3",
				timelineIndex = 219,
				timerOffset = 3.2999999523163,
				uuid = "5517525f-d68b-a4c2-b083-6916546053a3",
				version = 2.1,
			},
			inheritedIndex = 6,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    4地火，外地火穿外，内不动\n]]\nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6OutDpsA3[data.P6FirstArrowIdx] -- 穿外\n    else\n        p = data.P6OutTHA3[data.P6FirstArrowIdx] -- 穿正点\n    end\n    MuAiGuide.DirectTo(p.x, p.z, 2000)\nelseif data.P6FirstArrow == 2 then\n  -- 啥都不做\nend\nself.used = true\n",
							uuid = "b737fe7a-5425-8ae6-890d-c8af2cd54861",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1182.2,
				name = "宇宙天箭指路4",
				timelineIndex = 219,
				timerOffset = 5.3000001907349,
				uuid = "9641a15f-e151-d38d-bd3e-96f96b71619d",
				version = 2.1,
			},
			inheritedIndex = 7,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    5地火，\n    1.外地火D穿内TN穿END\n    2.内地火D不动TN穿正点\n]]\nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6OutDpsA4[data.P6FirstArrowIdx] -- 穿内\n    else\n        p = data.P6OutTHA4[data.P6FirstArrowIdx] -- 穿END\n    end\n    MuAiGuide.DirectTo(p.x, p.z, 2000)\nelseif data.P6FirstArrow == 2 then\n    if not MuAiGuide.IsDps(player.job) then\n        p = data.P6InTHA3[data.P6FirstArrowIdx] -- 穿正点\n        MuAiGuide.DirectTo(p.x, p.z, 2000)\n    end\nend\nself.used = true\n",
							uuid = "d2e22721-5581-aad6-954c-e016a9709576",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1182.2,
				name = "宇宙天箭指路5",
				timelineIndex = 219,
				timerOffset = 7.3000001907349,
				uuid = "f5ac3f08-31df-4468-ba21-1a2ce4222b45",
				version = 2.1,
			},
			inheritedIndex = 8,
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "b7ab71c8-8a19-aeb2-821c-2088b88b1b52",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1176.6000000000001 or top_timer>=1198.8 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"9d627cdf-ac53-f270-a240-11aec3bee2bd\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"9d627cdf-ac53-f270-a240-11aec3bee2bd\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"9d627cdf-ac53-f270-a240-11aec3bee2bd\"\nlocal top_frame_name=\"P6 第一次天箭 - 三点和MT正面\"\nlocal top_frame_stage=1176.6000000000001\nlocal top_frame_end=1198.8\nlocal top_frame_until=\"p6arrow1\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_aoes(ids)\n    local out={}\n    pulseAOEs=pulseAOEs or Argus.getCurrentAOEs() or {}\n    for _,a in pairs(pulseAOEs) do\n        if ids[a.aoeID] and a.x and a.z and a.startTime and a.duration then out[#out+1]=a end\n    end\n    table.sort(out,function(a,b)\n        if a.startTime==b.startTime then return (a.entityID or 0)<(b.entityID or 0) end\n        return a.startTime<b.startTime\n    end)\n    return out\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_cosmoArrow(round)\n    if not top_begin(\"P6 宇宙天箭第\"..round..\"次\",23500) then return end\n    top_runtime.arrow=top_runtime.arrow or {}\n    local state=top_runtime.arrow\n    if not state.mine then\n        local party,reason,mine=top_party()\n        if not party then top_wait(reason) return end\n        state.mine=mine\n    end\n    if not state.t then\n        local first=top_aoes({[31651]=true})\n        if #first<2 then top_wait(\"天箭首轮读条未齐\") return end\n        local minimum=first[1].startTime\n        local inFirst=false\n        for _,a in ipairs(first) do\n            if a.startTime<minimum+400 and (abs(a.x-100)<5 or abs(a.z-100)<5) then inFirst=true end\n        end\n        state.t=minimum+first[1].duration*1000\n        state.inside=inFirst\n    end\n    local waves=data.topGuideArrows and data.topGuideArrows[round]\n    if not waves then top_wait(\"天箭命中波次接收未初始化\") return end\n    local dt=Now()-state.t\n    if not waves.firstHit and dt>1200 then top_wait(\"缺少本轮首发天箭命中回执\") return end\n    local stage=waves.step\n    if stage>7 or (not state.inside and stage>=7) then\n        waves.complete=true;top_runtime.used=true;return\n    end\n    -- Dive changes tank/raid duties, but does not run a geometry solver.\n    if round==1 and not state.diving and #top_casts({[31654]=true})>0 then state.diving=true end\n    local diving=state.diving==true and stage>=4\n    local key=tostring(stage)..\":\"..tostring(diving)\n    if state.fixedKey==key and not top_runtime.guideWait then return end\n    if not state.fixedRoute then\n        local routes={[\"far\"]={[\"normal\"]={[1]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{90,110}},[2]={{100,93.5},{89.5,89.5},{89.5,89.5},{94.5,93},{99.5,95.5},{100,94},{100,93.5}},[3]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{90,110}},[4]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{90,110}},[5]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{90,110}},[6]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{90,110}},[7]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{90,110}},[8]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{90,110}}},[\"dive\"]={[1]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[2]={{100,93.5},{89.5,89.5},{89.5,89.5},{94.5,93},{99.5,95.5},{99.5,94.5},{99.5,94.5}},[3]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{104.5,99.5},{107,99.5},{107.5,99.5}},[4]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[5]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[6]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[7]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[8]={{90.5,109.5},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}}}},[\"near\"]={[\"normal\"]={[1]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90,110},{89.5,110.5},{90.5,109.5},{90,110}},[2]={{94.5,93.5},{99.5,95.5},{100,95.5},{94.5,94},{94.5,93.5},{99.5,95.5},{100,94},{100,93.5}},[3]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90,110},{89.5,110.5},{90.5,109.5},{90,110}},[4]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90,110},{89.5,110.5},{90.5,109.5},{90,110}},[5]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90,110},{89.5,110.5},{90.5,109.5},{90,110}},[6]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90,110},{89.5,110.5},{90.5,109.5},{90,110}},[7]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90,110},{89.5,110.5},{90.5,109.5},{90,110}},[8]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90,110},{89.5,110.5},{90.5,109.5},{90,110}}},[\"dive\"]={[1]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[2]={{94.5,93.5},{99.5,95.5},{100,95.5},{94.5,94},{94.5,94.5},{99.5,95.5},{99.5,94.5},{99.5,94.5}},[3]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{105.5,94.5},{104.5,99.5},{107,99.5},{107.5,99.5}},[4]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[5]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[6]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[7]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[8]={{93.98959235991434,106.01040764008566},{95.5,104.5},{95.5,104.5},{91,109},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}}}}}\n        state.fixedRoute=routes[state.inside and \"near\" or \"far\"]\n    end\n    local xy=state.fixedRoute[diving and \"dive\" or \"normal\"][state.mine][stage+1]\n    if not xy then top_wait(\"天箭当前步号无固定落点\") return end\n    local life=stage==0 and math.max(500,-dt) or 1400\n    if top_emit((state.inside and \"先内\" or \"先外\")..\"第\"..stage..\"步\",{x=xy[1],z=xy[2]},life) then\n        state.fixedKey=key\n    end\nend\n\ntop_cosmoArrow(1)\n",
				executeType = 2,
				mechanicTime = 1182.2,
				name = "P6 第一次天箭 - 三点和MT正面",
				timeRange = true,
				timelineIndex = 219,
				timerEndOffset = 16.6,
				timerStartOffset = -5.6,
				uuid = "9d627cdf-ac53-f270-a240-11aec3bee2bd",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideArrows=data.topGuideArrows or {}\ndata.topGuideArrows[1]={step=0}\nself.used=true\n",
							name = "动态指路",
							uuid = "07f03a11-c5e3-757e-882a-cc6f747a5898",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 1182.2,
				name = "P6 第1次天箭 - 波次初始化",
				timeRange = true,
				timelineIndex = 219,
				timerEndOffset = -6,
				timerStartOffset = -8,
				uuid = "2d63d69c-39db-7c1b-b232-b0a5f5f5a189",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideArrows and data.topGuideArrows[1]\nif s and (not s.lastHit or TimeSince(s.lastHit)>1000) then\n    s.firstHit=s.firstHit or Now();s.lastHit=Now();s.step=s.step+1\n    d(\"[MuAI TOP] P6第1次天箭命中波次=\"..s.step)\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"4dd5b483-42bb-a95e-bd85-02526b2bdc6e",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "fe83e18b-8986-9aa5-a0c7-ed691df55272",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31651,
								31652,
							},
							uuid = "4dd5b483-42bb-a95e-bd85-02526b2bdc6e",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 1182.2,
				name = "P6 第1次天箭 - 命中波次接收",
				timeRange = true,
				timelineIndex = 219,
				timerEndOffset = 17,
				timerStartOffset = -6,
				uuid = "2df2b1bc-e844-a611-868c-f21f7aced56f",
				version = 2.1,
			},
		},
	},
	[221] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "683cf6e4-5d7b-e76f-8a72-d6be7c22692b",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1198.3 or top_timer>=1201.8 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"ca794da1-21dc-15fb-a475-95082a2c0741\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"ca794da1-21dc-15fb-a475-95082a2c0741\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"ca794da1-21dc-15fb-a475-95082a2c0741\"\nlocal top_frame_name=\"P6 第一次龙炎 - 双T和六人分摊\"\nlocal top_frame_stage=1198.3\nlocal top_frame_end=1201.8\nlocal top_frame_after=\"p6arrow1\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_recentCast(ids,age)\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if c and ids[c.lastcastid] and c.timesincecast and c.timesincecast>=0 and c.timesincecast<age then return e end\n    end\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_cosmoDive(round)\n    if not top_begin(\"P6 宇宙龙炎\",6500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss=top_casts({[31654]=true})[1] or top_recentCast({[31654]=true},3500)\n    if not boss then top_wait(\"宇宙龙炎读条未就绪\") return end\n    if not top_runtime.divePlan then\n        if round==1 then\n            top_runtime.divePlan={raid=top_point(5*pi/4,13),mt={x=100,z=94.5},st={x=107.5,z=100}}\n        else\n            local path=data.topGuideP6Path and data.topGuideP6Path[2]\n            if not path or path.step<6 or not path.updatedAt or TimeSince(path.updatedAt)>2500 then\n                top_wait(\"等待本轮第六黄圈及地火方向\") return\n            end\n            -- Continue 45 degrees beyond the sixth bait. Tanks exit to their\n            -- left/right while facing the boss, keeping both closer than the raid.\n            local a=path.a+path.sign*3*pi/4\n            top_runtime.divePlan={raid=top_point(a,13.5),mt=top_point(a+pi/8,4.5),st=top_point(a-7*pi/8,7.5)}\n        end\n    end\n    local p=mine==2 and top_runtime.divePlan.mt or mine==3 and top_runtime.divePlan.st or top_runtime.divePlan.raid\n    if top_emit(mine==2 and \"MT近点左出\" or mine==3 and \"ST近点右出\" or \"六人沿本轮方向分摊\",p,1700) then top_runtime.used=true end\nend\ntop_cosmoDive(1)\n",
				executeType = 2,
				mechanicTime = 1199.3,
				name = "P6 第一次龙炎 - 双T和六人分摊",
				timeRange = true,
				timelineIndex = 221,
				timerEndOffset = 2.5,
				timerStartOffset = -1,
				uuid = "ca794da1-21dc-15fb-a475-95082a2c0741",
				version = 2.1,
			},
		},
	},
	[224] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "MuAiGuide.DirectTo(100, 100, 5000)\nself.used = true",
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "e2367d1a-61a5-a7c6-b2a8-d38d5ca63d92",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1207,
				name = "Go to Mid",
				timelineIndex = 224,
				timerOffset = 3.6,
				uuid = "72275ec6-388c-d1c8-89ea-477123e2cb1e",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "9ca43fad-a2f9-f921-8a0c-60838e7b759e",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1204 or top_timer>=1210.6 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"2e146416-2e2f-e75a-b9bf-a30ed9680196\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"2e146416-2e2f-e75a-b9bf-a30ed9680196\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"2e146416-2e2f-e75a-b9bf-a30ed9680196\"\nlocal top_frame_name=\"P6 闪光风 - 双T近远点\"\nlocal top_frame_stage=1204\nlocal top_frame_end=1210.6\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_autoAttacks()\n    if not top_begin(\"P6 闪光风双目标\",6500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=12256\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15725 and Argus.isEntityVisible(e) then boss=e;break end\n    end\n    if not boss then top_wait(\"阿尔法欧米茄实体未就绪\") return end\n    local tank\n    if boss.targetid==party[2].id then tank=2 elseif boss.targetid==party[3].id then tank=3\n    else top_wait(\"BOSS当前仇恨目标不是已分配坦克\") return end\n    local p={x=100,z=106}\n    if mine==tank then p={x=100,z=92}\n    elseif mine==2 or mine==3 then p={x=100,z=119} end\n    top_emit(mine==tank and \"当前目标坦克近点\" or ((mine==2 or mine==3) and \"另一坦克最远点\" or \"人群避开双T\"),p,1500)\nend\ntop_autoAttacks()\n",
				executeType = 2,
				mechanicTime = 1207,
				name = "P6 闪光风 - 双T近远点",
				timeRange = true,
				timelineIndex = 224,
				timerEndOffset = 3.6,
				timerStartOffset = -3,
				uuid = "2e146416-2e2f-e75a-b9bf-a30ed9680196",
				version = 2.1,
			},
		},
	},
	[227] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if data.p6exaspots == nil then data.p6exaspots = {} end\nlocal ent = TensorCore.mGetEntity(eventArgs.entityID)\nlocal heading = TensorCore.getHeadingToTarget(ent.pos, {x=100,y=0,z=100})\nlocal pos = TensorCore.getPosInDirection(ent.pos, heading, 9)\ntable.insert(data.p6exaspots,pos)\nself.used = true",
							conditions = 
							{
								
								{
									"abe7e47a-539c-7c8d-b900-6087d938f5eb",
									true,
								},
							},
							uuid = "62d4241e-4496-2690-81a4-db47bf3006e2",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31661,
							uuid = "abe7e47a-539c-7c8d-b900-6087d938f5eb",
							version = 5,
						},
					},
				},
				eventType = 3,
				loop = true,
				mechanicTime = 1215.4,
				name = "get exa pos",
				timeRange = true,
				timelineIndex = 227,
				timerEndOffset = 5,
				timerStartOffset = -15,
				uuid = "6b2cf48c-2a17-de33-b05a-5ec6c281d2e6",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local pos1 = data.p6exaspots[1]\nlocal pos2 = data.p6exaspots[2]\nlocal center = {x = 100,y=0,z=100}\nlocal cross = (pos1.x - 100) * (pos2.z-100) - (pos1.z-100) * (pos2.x-100)\nif cross > 0 then\n    pos1 = TensorCore.rotatePosAroundPos(center, pos1, math.pi/4+22.5/180*math.pi)\n    pos2 = TensorCore.rotatePosAroundPos(center, pos2, math.pi/4+22.5/180*math.pi)\nelse\n    pos1 = TensorCore.rotatePosAroundPos(center, pos1, -math.pi/4-22.5/180*math.pi)\n    pos2 = TensorCore.rotatePosAroundPos(center, pos2, -math.pi/4-22.5/180*math.pi)\nend\nlocal heading = TensorCore.getHeadingToTarget(pos1, pos2)\nlocal heading2 = TensorCore.getHeadingToTarget(center, pos1)\ndata.p6exaspots = nil\nself.used = true\n",
							conditions = 
							{
								
								{
									"40a4dcda-11dd-266a-b307-58516db08544",
									true,
								},
							},
							uuid = "61076d2b-444c-8043-9431-8e8e4ab4aaa6",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return data.p6exaspots ~= nil and table.size(data.p6exaspots) == 4",
							uuid = "40a4dcda-11dd-266a-b307-58516db08544",
							version = 5,
						},
					},
				},
				mechanicTime = 1215.4,
				name = "draw arrow",
				timeRange = true,
				timelineIndex = 227,
				timerEndOffset = 5,
				timerStartOffset = -15,
				uuid = "23186db4-eace-4604-973b-b173b9e1e565",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "c4754b34-09d6-7fd7-b4c8-5dfa9cad9d3d",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1209.4 or top_timer>=1233.0 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"45b819d4-306e-990b-8d1f-d56556ebe4fc\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"45b819d4-306e-990b-8d1f-d56556ebe4fc\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"45b819d4-306e-990b-8d1f-d56556ebe4fc\"\nlocal top_frame_name=\"P6 第一次地火 - 六连黄圈\"\nlocal top_frame_stage=1209.4\nlocal top_frame_end=1233.0\nlocal top_frame_until=\"p6yellow1\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_aoes(ids)\n    local out={}\n    pulseAOEs=pulseAOEs or Argus.getCurrentAOEs() or {}\n    for _,a in pairs(pulseAOEs) do\n        if ids[a.aoeID] and a.x and a.z and a.startTime and a.duration then out[#out+1]=a end\n    end\n    table.sort(out,function(a,b)\n        if a.startTime==b.startTime then return (a.entityID or 0)<(b.entityID or 0) end\n        return a.startTime<b.startTime\n    end)\n    return out\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_angle(p, c)\n    c = c or {x=100,z=100}\n    return math.atan2(p.x-c.x,c.z-p.z) % (2*pi)\nend\nlocal function top_delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_exaflare(round)\n    if not top_begin(\"P6 地火和六连黄圈第\"..round..\"次\",23500) then return end\n    data.topGuideP6Path=data.topGuideP6Path or {}\n    if not top_runtime.exaPlan then\n        local all=top_aoes({[31661]=true})\n        if #all~=4 then top_wait(\"本轮四个不同地火读条未齐\") return end\n        local seen={}\n        for _,a in ipairs(all) do\n            if not a.entityID or seen[a.entityID] then top_wait(\"地火实体尚未唯一确定\") return end\n            seen[a.entityID]=true\n        end\n        local a,b=top_angle({x=all[1].x,z=all[1].z}),top_angle({x=all[2].x,z=all[2].z})\n        local delta=top_delta(b,a)\n        if abs(abs(delta)-pi/4)>0.12 then top_wait(\"地火首两点夹角异常\") return end\n        local sign=delta>0 and 1 or -1\n        top_runtime.exaPlan={a=a-sign*3*pi/8,sign=sign}\n    end\n    local plan=top_runtime.exaPlan\n    if not top_runtime.fixedPuddleStart and top_timer>=1220.4-0.75 then\n        local groups={}\n        for _,a in ipairs(top_aoes({[31663]=true})) do\n            local group=groups[#groups]\n            if not group or a.startTime-group.t>350 then group={t=a.startTime,ids={},count=0};groups[#groups+1]=group end\n            if a.entityID and not group.ids[a.entityID] then group.ids[a.entityID]=true;group.count=group.count+1 end\n        end\n        for _,group in ipairs(groups) do\n            if group.count==8 then\n                local locked=top_timer-TimeSince(group.t)/1000\n                -- The unique first-puddle node disambiguates a late entry into a later group.\n                local index=math.floor((locked-1220.4)/2+0.5)\n                if index>=0 and index<=5 then\n                    top_runtime.fixedPuddleStart=locked-index*2\n                    break\n                end\n            end\n        end\n    end\n    local first=top_runtime.fixedPuddleStart\n    -- A 150ms margin covers the 94ms cumulative drift observed over all six locks.\n    local step=first and math.max(0,math.min(6,1+math.floor((top_timer-first-0.15)/2))) or 0\n    if not first and top_timer>=1220.4+0.75 then top_wait(\"首批黄圈锁定快照暂未就绪\") return end\n    data.topGuideP6Path[round]={step=step,a=plan.a,sign=plan.sign,updatedAt=Now()}\n    if step>=6 then top_runtime.used=true return end\n    if top_runtime.fixedPuddleStep==step and not top_runtime.guideWait then return end\n    local p={x=100,z=100}\n    if step>0 then p=top_point(plan.a+plan.sign*math.max(0,step-2)*pi/6,step==1 and 8 or 15) end\n    if top_emit(step==0 and \"场中引导首个黄圈\" or \"第\"..(step+1)..\"个黄圈\",p,1400) then\n        top_runtime.fixedPuddleStep=step\n    end\nend\n\ntop_exaflare(1)\n",
				executeType = 2,
				mechanicTime = 1215.4,
				name = "P6 第一次地火 - 六连黄圈",
				timeRange = true,
				timelineIndex = 227,
				timerEndOffset = 17.6,
				timerStartOffset = -6,
				uuid = "45b819d4-306e-990b-8d1f-d56556ebe4fc",
				version = 2.1,
			},
		},
	},
	[234] = 
	{
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				eventType = 12,
				execute = "-- Bounded immediate input retry; completion belongs to this mechanic.\nlocal timer=TensorReactions_CurrentTimer\nif type(timer)~=\"number\" or timer<1231 or timer>=1239.5 then return end\ndata.topReviewSolvers=data.topReviewSolvers or {}\nlocal state=data.topReviewSolvers[\"c050cd90-57ed-215b-b838-f52034d5beec\"]\nif not state or (state.timer and timer<state.timer-0.25) then\n    state={};data.topReviewSolvers[\"c050cd90-57ed-215b-b838-f52034d5beec\"]=state\nend\nstate.timer=timer\nif state.done then return end\nlocal now=Now()\nif state.pulse and now>=state.pulse and now-state.pulse<150 then return end\nstate.pulse=now\nlocal function wait(reason)\n    if state.wait~=reason then d(\"[MuAI TOP] p6第一次8方 等待: \"..reason);state.wait=reason end\nend\nlocal top_frame_owner=\"c050cd90-57ed-215b-b838-f52034d5beec\"\nlocal top_frame_name=\"p6第一次8方\"\nlocal top_frame_stage=1231\nlocal top_frame_end=1239.5\nlocal top_frame_after=\"p6yellow1\"\nlocal top_frame_until=\"p6protean1\"\nlocal top_direct_step=0\nlocal function top_direct(x,z,life,size,delay)\n    if type(x)~=\"number\" or type(z)~=\"number\" or x~=x or z~=z or type(life)~=\"number\" or life<=0 then\n        d(\"[MuAI TOP] 当前指路落点无效: \"..top_frame_name) return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then return false end\n    top_direct_step=top_direct_step+1\n    local key=top_frame_owner..\":\"..top_direct_step\n    local after,untilSignal=top_frame_after,top_frame_until\n    local stage=top_frame_stage\n    local start=timer+(delay or 0)/1000\n    local finish=start+life/1000\n    if top_frame_owner==\"7de411c0-7b2b-b72b-bcd6-8451ee4dbd34\" then\n        if top_direct_step==1 then untilSignal=\"p2knockback\"\n        else after,untilSignal=\"p2knockback\",nil;stage=stage+0.001;start=timer end\n    end\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[key]={owner=key,name=top_frame_name,point={x=x,z=z},\n        startTime=start,endTime=math.min(finish,top_frame_end),stage=stage,issued=timer,after=after,untilSignal=untilSignal}\n    return true\nend\nlocal drawTime=(1239.5-timer)*1000\nlocal player = TensorCore.mGetPlayer()\nlocal party = MuAiGuide.Party\nlocal slots = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal roles = {}\nlocal ready = type(party) == \"table\"\nif ready then\n    for index, slot in ipairs(slots) do\n        local member = party[slot]\n        local id = member and member.id\n        if type(id) ~= \"number\" or id <= 0 or roles[id] ~= nil then\n            ready = false\n            break\n        end\n        roles[id] = index\n    end\nend\nlocal groupPos = (ready and player and roles[player.id]) or nil\nif groupPos==nil then wait(\"当前八人职责未就绪\");return end\nif groupPos == 1 then\n    top_direct(91, 100, drawTime)      -- H1\nelseif groupPos == 2 then\n    top_direct(100, 91, drawTime)      -- MT\nelseif groupPos == 3 then\n    top_direct(109, 100, drawTime)    -- ST\nelseif groupPos == 4 then\n    top_direct(93.5, 106.5, drawTime)  -- D1\nelseif groupPos == 5 then\n    top_direct(106.5, 106.5, drawTime) -- D2\nelseif groupPos == 6 then\n    top_direct(93.5, 93.5, drawTime)   -- D3\nelseif groupPos == 7 then\n    top_direct(106.5, 93.5, drawTime)  -- D4\nelseif groupPos == 8 then\n    top_direct(100, 109, drawTime)  -- H2\nend\nstate.done=true\n",
				executeType = 2,
				mechanicTime = 1236,
				name = "p6第一次8方",
				timeRange = true,
				timelineIndex = 234,
				timerEndOffset = 3.5,
				timerOffset = -5,
				timerStartOffset = -5,
				uuid = "c050cd90-57ed-215b-b838-f52034d5beec",
				version = 2.1,
			},
		},
	},
	[235] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "MuAiGuide.DirectTo(100, 113, 4000, 0.5)\nself.used = true",
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "6f44731a-4583-8430-aca5-3c6879f01708",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1238,
				name = "1档",
				timelineIndex = 235,
				uuid = "cc4d5d05-7ef6-e047-bce2-f83e666f5856",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "7b1559fe-57e2-f00b-981c-3d674121e60d",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1238.2 or top_timer>=1245.8 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"43b48f9c-25b0-5d68-bc68-a1cd0f4e451f\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"43b48f9c-25b0-5d68-bc68-a1cd0f4e451f\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"43b48f9c-25b0-5d68-bc68-a1cd0f4e451f\"\nlocal top_frame_name=\"P6 第一次波动炮 - C点挡枪\"\nlocal top_frame_stage=1238.2\nlocal top_frame_end=1245.8\nlocal top_frame_after=\"p6protean1\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_wildCharge(round)\n    if not top_begin(\"P6 波动炮挡枪\",round==2 and 7900 or 7500) then return end\n    if round==2 and not (data.topGuideArrows and data.topGuideArrows[2] and data.topGuideArrows[2].complete) then\n        top_wait(\"等待第二次天箭实际末轮命中\") return\n    end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    -- This team's ST takes the front, MT follows, then the six-person group.\n    local pos={x=100,z=110}\n    if mine==2 then pos={x=100,z=106.5} elseif mine==3 then pos={x=100,z=105} end\n    if top_emit(\"C点挡枪职责\",pos,top_runtime.guideLifetime) then top_runtime.used=true end\nend\ntop_wildCharge(1)\n",
				executeType = 2,
				mechanicTime = 1238,
				name = "P6 第一次波动炮 - C点挡枪",
				timeRange = true,
				timelineIndex = 235,
				timerEndOffset = 7.8,
				timerStartOffset = 0.2,
				uuid = "43b48f9c-25b0-5d68-bc68-a1cd0f4e451f",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topP6FirstProteanResolved=TensorReactions_CurrentTimer\nself.used=true",
							conditions = 
							{
								
								{
									"e112f62d-075a-340c-85d5-9aaf0c6b535b",
									true,
								},
							},
							name = "记录交接",
							uuid = "b63e8e46-5bde-5b15-a239-f92c887d045a",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "实际命中",
							spellIDList = 
							{
								31659,
							},
							uuid = "e112f62d-075a-340c-85d5-9aaf0c6b535b",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 1238,
				name = "P6 第一次八方 - 第二批命中交接",
				timeRange = true,
				timelineIndex = 235,
				timerEndOffset = 1.5,
				timerStartOffset = -0.5,
				uuid = "de7c8b74-729b-1fb5-afbb-dc7529cd7f23",
				version = 2.1,
			},
		},
	},
	[239] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_8765c620_81a4ec03\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_8765c620_81a4ec03 = trState\nend\ntrState.lastTimer = trTime\n-- Resolve the current MuAi assignment in this mechanic's own action.\ntrState.waitStarted = trState.waitStarted or Now()\nlocal elapsed = TimeSince(trState.waitStarted)\nlocal drawTime = 4000 - elapsed\nif drawTime <= 0 then data.MuAiGuideTopQueue_8765c620_81a4ec03 = nil; self.used = true; return end\nlocal player = TensorCore.mGetPlayer()\nlocal party = MuAiGuide.Party\nlocal slots = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal roles = {}\nlocal ready = type(party) == \"table\"\nif ready then\n    for index, slot in ipairs(slots) do\n        local member = party[slot]\n        local id = member and member.id\n        if type(id) ~= \"number\" or id <= 0 or roles[id] ~= nil then\n            ready = false\n            break\n        end\n        roles[id] = index\n    end\nend\nlocal groupPos = (ready and player and roles[player.id]) or nil\nif groupPos == nil then\n    if elapsed >= 2000 then\n        d(\"[MuAI TOP] 本次八方指路跳过: 当前八人职责未就绪\")\n        data.MuAiGuideTopQueue_8765c620_81a4ec03 = nil; self.used = true\n    end\n    return\nend\nif groupPos == 1 then\n    MuAiGuide.DirectTo(87, 100, drawTime)      -- H1\nelseif groupPos == 2 then\n    MuAiGuide.DirectTo(100, 87, drawTime)      -- MT\nelseif groupPos == 3 then\n    MuAiGuide.DirectTo(113, 100, drawTime)     -- ST\nelseif groupPos == 4 then\n    MuAiGuide.DirectTo(92, 108, drawTime)  -- D1\nelseif groupPos == 5 then\n    MuAiGuide.DirectTo(108, 108, drawTime) -- D2\nelseif groupPos == 6 then\n    MuAiGuide.DirectTo(92, 92, drawTime)   -- D3\nelseif groupPos == 7 then\n    MuAiGuide.DirectTo(108, 92, drawTime)  -- D4\nelseif groupPos == 8 then\n    MuAiGuide.DirectTo(100, 113, drawTime)     -- H2\nend\ndata.MuAiGuideTopQueue_8765c620_81a4ec03 = nil; self.used = true",
							conditions = 
							{
								
								{
									"52fd67eb-4645-cf08-a7f8-55d487564b5e",
									true,
								},
							},
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "81a4ec03-5441-5266-a43a-82893301fbe3",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "local player = TensorCore.mGetPlayer()\nlocal party = MuAiGuide.Party\nif player == nil or type(party) ~= \"table\" then return false end\nfor _, slot in ipairs({\"D1\", \"D2\", \"D3\", \"D4\"}) do\n    local member = party[slot]\n    if member and member.id == player.id then return true end\nend\nreturn false\n",
							uuid = "52fd67eb-4645-cf08-a7f8-55d487564b5e",
							version = 5,
						},
					},
				},
				enabled = false,
				mechanicTime = 1249.3,
				name = "8方去自己点",
				timelineIndex = 239,
				timerOffset = 3,
				uuid = "8765c620-f1f8-8278-9737-118bbcb95717",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "73992f2c-936f-7719-b8b4-99b059f3917b",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1246.3 or top_timer>=1252.8999999999999 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"4b7370b7-9bcb-fe54-b190-e1f025633b8f\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"4b7370b7-9bcb-fe54-b190-e1f025633b8f\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"4b7370b7-9bcb-fe54-b190-e1f025633b8f\"\nlocal top_frame_name=\"P6 闪光风 - 双T近远点\"\nlocal top_frame_stage=1246.3\nlocal top_frame_end=1252.8999999999999\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_autoAttacks()\n    if not top_begin(\"P6 闪光风双目标\",6500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=12256\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15725 and Argus.isEntityVisible(e) then boss=e;break end\n    end\n    if not boss then top_wait(\"阿尔法欧米茄实体未就绪\") return end\n    local tank\n    if boss.targetid==party[2].id then tank=2 elseif boss.targetid==party[3].id then tank=3\n    else top_wait(\"BOSS当前仇恨目标不是已分配坦克\") return end\n    local p={x=100,z=106}\n    if mine==tank then p={x=100,z=92}\n    elseif mine==2 or mine==3 then p={x=100,z=119} end\n    top_emit(mine==tank and \"当前目标坦克近点\" or ((mine==2 or mine==3) and \"另一坦克最远点\" or \"人群避开双T\"),p,1500)\nend\ntop_autoAttacks()\n",
				executeType = 2,
				mechanicTime = 1249.3,
				name = "P6 闪光风 - 双T近远点",
				timeRange = true,
				timelineIndex = 239,
				timerEndOffset = 3.6,
				timerStartOffset = -3,
				uuid = "4b7370b7-9bcb-fe54-b190-e1f025633b8f",
				version = 2.1,
			},
		},
	},
	[242] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local arrowPos = TensorCore.mGetEntity(eventArgs.entityID).pos\nif data.P6SecondArrow == nil then\n    local disSqrType = (arrowPos.x - 100) ^ 2 + (arrowPos.z - 100) ^ 2\n    local player = TensorCore.mGetPlayer()\n    local list\n    if disSqrType > 500 then\n        list = data.p6ArrowStayOut\n        data.P6SecondArrow = 1 --外\n    else\n        list = data.p6ArrowStayIn\n        data.P6SecondArrow = 2 --内\n    end\n    local groupPos = data.TopJobOrder[player.job]\n    if groupPos == 1 or groupPos == 4 then      -- H1 D1\n        data.P6SecondArrowIdx = 3\n    elseif groupPos == 2 or groupPos == 6 then  -- MT D3\n        data.P6SecondArrowIdx = 4\n    elseif groupPos == 3 or groupPos == 7 then  -- ST D4\n        data.P6SecondArrowIdx = 1\n    elseif groupPos == 5 or groupPos == 8 then  -- H2 D2\n        data.P6SecondArrowIdx = 2\n    end\n    MuAiGuide.DirectTo(list[data.P6SecondArrowIdx].x, list[data.P6SecondArrowIdx].z, 6000)\nend\n",
							conditions = 
							{
								
								{
									"4b5958d8-2f4e-25c3-8d4a-dc9aef3d6e01",
									true,
								},
							},
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "9aa97312-8414-bbc4-aa1c-b477225b1c57",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31651,
							uuid = "4b5958d8-2f4e-25c3-8d4a-dc9aef3d6e01",
							version = 5,
						},
					},
				},
				enabled = false,
				eventType = 3,
				mechanicTime = 1258.7,
				name = "宇宙天箭指路",
				randomOffset = 20,
				timelineIndex = 242,
				timerOffset = -20,
				uuid = "fc7bf005-5027-e813-88dc-7f6adfa0f94a",
				version = 2.1,
			},
			inheritedIndex = 1,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    1地火，内穿 外穿外\n]]\nlocal p\nif data.P6FirstArrow == 1 then\n    p = data.P6OutA1[data.P6SecondArrowIdx]\nelseif data.P6FirstArrow == 2 then\n    p = data.P6InA1[data.P6SecondArrowIdx]\nend\nMuAiGuide.DirectTo(p.x, p.z, 2000)\nself.used = true\n",
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "b737fe7a-5425-8ae6-890d-c8af2cd54861",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1258.7,
				name = "宇宙天箭指路1",
				timelineIndex = 242,
				timerOffset = -0.69999998807907,
				uuid = "4c742387-a25f-cfb8-bc0e-b8f65ef82635",
				version = 2.1,
			},
			inheritedIndex = 2,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    5地火，\n    1.外地火D穿内TN穿END\n    2.内地火D不动TN穿正点\n]]\nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6OutDpsA4[data.P6SecondArrowIdx] -- 穿内\n    else\n        p = data.P6OutTHA4[data.P6SecondArrowIdx] -- 穿END\n    end\n    MuAiGuide.DirectTo(p.x, p.z, 2000)\nelseif data.P6FirstArrow == 2 then\n    if not MuAiGuide.IsDps(player.job) then\n        p = data.P6InTHA3[data.P6SecondArrowIdx] -- 穿正点\n        MuAiGuide.DirectTo(p.x, p.z, 2000)\n    end\nend\nself.used = true\n",
							uuid = "d2e22721-5581-aad6-954c-e016a9709576",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1258.7,
				name = "宇宙天箭指路5",
				timelineIndex = 242,
				timerOffset = 7.3000001907349,
				uuid = "573b8f06-5d4c-ad6e-9f2a-49d4265ac2d4",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    6地火，\n    1.外地火：不动\n    2.内地火：D穿内TN穿正点\n]]\nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    -- 啥都不做\nelseif data.P6FirstArrow == 2 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6InDpsA3[data.P6SecondArrowIdx] --穿进去\n    else\n        p = data.P6InTHA4[data.P6SecondArrowIdx] -- 穿END\n    end\n    MuAiGuide.DirectTo(p.x, p.z, 2000)\nend\nself.used = true\n",
							uuid = "02ccf6c4-073a-1293-96c5-a29923b0c6b4",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1258.7,
				name = "宇宙天箭指路6",
				timelineIndex = 242,
				timerOffset = 9.3000001907349,
				uuid = "132bbbea-274a-5fbc-8dea-0961a8e64626",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1258.7,
				name = "宇宙天箭指路2（占位）",
				timelineIndex = 242,
				timerOffset = 2,
				uuid = "5a633deb-959f-5a80-b496-a5d44914f4e6",
				version = 2.1,
			},
			inheritedIndex = 5,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    3地火\n        1.外地火穿内\n        2.内地火穿外\n]] \nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6OutDpsA2[data.P6SecondArrowIdx] -- 穿内\n    else\n        p = data.P6OutTHA2[data.P6SecondArrowIdx] -- 穿内贴正点\n    end\nelseif data.P6FirstArrow == 2 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6InDpsA2[data.P6SecondArrowIdx] -- 穿外\n    else\n        p = data.P6InTHA2[data.P6SecondArrowIdx] -- 穿外贴正点\n    end\nend\nd(data.TopJobOrder[player.job])\nself.used = true\n",
							gVar = "ACR_TensorMagnum2_CD",
							uuid = "b737fe7a-5425-8ae6-890d-c8af2cd54861",
							version = 2.2,
						},
						inheritedIndex = 1,
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1258.7,
				name = "宇宙天箭指路3",
				timelineIndex = 242,
				timerOffset = 3.2999999523163,
				uuid = "f526ba6a-e238-faa7-9d5e-afc1d531d346",
				version = 2.1,
			},
			inheritedIndex = 6,
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "--[[\n    4地火，外地火穿外，内不动\n]]\nlocal p\nlocal player = TensorCore.mGetPlayer()\nif data.P6FirstArrow == 1 then\n    if MuAiGuide.IsDps(player.job) then\n        p = data.P6OutDpsA3[data.P6SecondArrowIdx] -- 穿外\n    else\n        p = data.P6OutTHA3[data.P6SecondArrowIdx] -- 穿正点\n    end\n    MuAiGuide.DirectTo(p.x, p.z, 2000)\nelseif data.P6FirstArrow == 2 then\n  -- 啥都不做\nend\nself.used = true\n",
							uuid = "b737fe7a-5425-8ae6-890d-c8af2cd54861",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1258.7,
				name = "宇宙天箭指路4",
				timelineIndex = 242,
				timerOffset = 5.3000001907349,
				uuid = "d1a41824-7b18-15ea-af6a-aa977b4dfda3",
				version = 2.1,
			},
			inheritedIndex = 7,
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "1ddc1a6b-c7f4-5910-bf66-76034bf36099",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1253.1000000000001 or top_timer>=1275.3 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"53fa7eaa-d786-3063-aa11-4fb2dc6ceeca\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"53fa7eaa-d786-3063-aa11-4fb2dc6ceeca\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"53fa7eaa-d786-3063-aa11-4fb2dc6ceeca\"\nlocal top_frame_name=\"P6 第二次天箭 - 职责八方\"\nlocal top_frame_stage=1253.1000000000001\nlocal top_frame_end=1275.3\nlocal top_frame_until=\"p6arrow2\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_aoes(ids)\n    local out={}\n    pulseAOEs=pulseAOEs or Argus.getCurrentAOEs() or {}\n    for _,a in pairs(pulseAOEs) do\n        if ids[a.aoeID] and a.x and a.z and a.startTime and a.duration then out[#out+1]=a end\n    end\n    table.sort(out,function(a,b)\n        if a.startTime==b.startTime then return (a.entityID or 0)<(b.entityID or 0) end\n        return a.startTime<b.startTime\n    end)\n    return out\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_cosmoArrow(round)\n    if not top_begin(\"P6 宇宙天箭第\"..round..\"次\",23500) then return end\n    top_runtime.arrow=top_runtime.arrow or {}\n    local state=top_runtime.arrow\n    if not state.mine then\n        local party,reason,mine=top_party()\n        if not party then top_wait(reason) return end\n        state.mine=mine\n    end\n    if not state.t then\n        local first=top_aoes({[31651]=true})\n        if #first<2 then top_wait(\"天箭首轮读条未齐\") return end\n        local minimum=first[1].startTime\n        local inFirst=false\n        for _,a in ipairs(first) do\n            if a.startTime<minimum+400 and (abs(a.x-100)<5 or abs(a.z-100)<5) then inFirst=true end\n        end\n        state.t=minimum+first[1].duration*1000\n        state.inside=inFirst\n    end\n    local waves=data.topGuideArrows and data.topGuideArrows[round]\n    if not waves then top_wait(\"天箭命中波次接收未初始化\") return end\n    local dt=Now()-state.t\n    if not waves.firstHit and dt>1200 then top_wait(\"缺少本轮首发天箭命中回执\") return end\n    local stage=waves.step\n    if stage>7 or (not state.inside and stage>=7) then\n        waves.complete=true;top_runtime.used=true;return\n    end\n    -- Dive changes tank/raid duties, but does not run a geometry solver.\n    if round==1 and not state.diving and #top_casts({[31654]=true})>0 then state.diving=true end\n    local diving=state.diving==true and stage>=4\n    local key=tostring(stage)..\":\"..tostring(diving)\n    if state.fixedKey==key and not top_runtime.guideWait then return end\n    if not state.fixedRoute then\n        local routes={[\"far\"]={[\"normal\"]={[1]={{90.5,100},{87.5,89.5},{87,89.5},{84.5,94.5},{86.5,99.5},{84.5,100},{86.5,100}},[2]={{100,90.5},{89.5,87.5},{89.5,87},{94.5,84.5},{99.5,86.5},{100,84.5},{100,86.5}},[3]={{109.5,100},{112.5,89.5},{113,89.5},{115.5,94.5},{113.5,99.5},{115.5,100},{113.5,100}},[4]={{91,109},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[5]={{109,109},{110.5,110.5},{110.5,110.5},{109.5,109.5},{110.5,110.5},{109.5,109.5},{109,109}},[6]={{91,91},{89.5,89.5},{89.5,89.5},{90.5,90.5},{89.5,89.5},{90.5,90.5},{91,91}},[7]={{109,91},{110.5,89.5},{110.5,89.5},{109.5,90.5},{110.5,89.5},{109.5,90.5},{109,91}},[8]={{100,109.5},{89.5,112.5},{89.5,113},{94.5,115.5},{99.5,113.5},{100,115.5},{100,113.5}}},[\"dive\"]={[1]={{90.5,100},{87.5,89.5},{87,89.5},{84.5,94.5},{86.5,99.5},{84.5,100},{86.5,100}},[2]={{100,90.5},{89.5,87.5},{89.5,87},{94.5,84.5},{99.5,86.5},{100,84.5},{100,86.5}},[3]={{109.5,100},{112.5,89.5},{113,89.5},{115.5,94.5},{113.5,99.5},{115.5,100},{113.5,100}},[4]={{91,109},{89.5,110.5},{89.5,110.5},{90.5,109.5},{89.5,110.5},{90.5,109.5},{91,109}},[5]={{109,109},{110.5,110.5},{110.5,110.5},{109.5,109.5},{110.5,110.5},{109.5,109.5},{109,109}},[6]={{91,91},{89.5,89.5},{89.5,89.5},{90.5,90.5},{89.5,89.5},{90.5,90.5},{91,91}},[7]={{109,91},{110.5,89.5},{110.5,89.5},{109.5,90.5},{110.5,89.5},{109.5,90.5},{109,91}},[8]={{100,109.5},{89.5,112.5},{89.5,113},{94.5,115.5},{99.5,113.5},{100,115.5},{100,113.5}}}},[\"near\"]={[\"normal\"]={[1]={{94,94},{95.5,99.5},{84.5,100},{86.5,94.5},{87,94.5},{87,99.5},{84.5,100},{86.5,100}},[2]={{94,94},{99.5,95.5},{100,84.5},{94.5,86.5},{94.5,87},{99.5,87},{100,84.5},{100,86.5}},[3]={{106,94},{104.5,99.5},{115.5,100},{113.5,94.5},{113,94.5},{113,99.5},{115.5,100},{113.5,100}},[4]={{94,106},{95.5,104.5},{95.5,104.5},{91.5,108.5},{91,109},{89.5,110.5},{90.5,109.5},{91,109}},[5]={{106,106},{104.5,104.5},{104.5,104.5},{108.5,108.5},{109,109},{110.5,110.5},{109.5,109.5},{109,109}},[6]={{94,94},{95.5,95.5},{95.5,95.5},{91.5,91.5},{91,91},{89.5,89.5},{90.5,90.5},{91,91}},[7]={{106,94},{104.5,95.5},{104.5,95.5},{108.5,91.5},{109,91},{110.5,89.5},{109.5,90.5},{109,91}},[8]={{94,106},{99.5,104.5},{100,115.5},{94.5,113.5},{94.5,113},{99.5,113},{100,115.5},{100,113.5}}},[\"dive\"]={[1]={{94,94},{95.5,99.5},{84.5,100},{86.5,94.5},{87,94.5},{87,99.5},{84.5,100},{86.5,100}},[2]={{94,94},{99.5,95.5},{100,84.5},{94.5,86.5},{94.5,87},{99.5,87},{100,84.5},{100,86.5}},[3]={{106,94},{104.5,99.5},{115.5,100},{113.5,94.5},{113,94.5},{113,99.5},{115.5,100},{113.5,100}},[4]={{94,106},{95.5,104.5},{95.5,104.5},{91.5,108.5},{91,109},{89.5,110.5},{90.5,109.5},{91,109}},[5]={{106,106},{104.5,104.5},{104.5,104.5},{108.5,108.5},{109,109},{110.5,110.5},{109.5,109.5},{109,109}},[6]={{94,94},{95.5,95.5},{95.5,95.5},{91.5,91.5},{91,91},{89.5,89.5},{90.5,90.5},{91,91}},[7]={{106,94},{104.5,95.5},{104.5,95.5},{108.5,91.5},{109,91},{110.5,89.5},{109.5,90.5},{109,91}},[8]={{94,106},{99.5,104.5},{100,115.5},{94.5,113.5},{94.5,113},{99.5,113},{100,115.5},{100,113.5}}}}}\n        state.fixedRoute=routes[state.inside and \"near\" or \"far\"]\n    end\n    local xy=state.fixedRoute[diving and \"dive\" or \"normal\"][state.mine][stage+1]\n    if not xy then top_wait(\"天箭当前步号无固定落点\") return end\n    local life=stage==0 and math.max(500,-dt) or 1400\n    if top_emit((state.inside and \"先内\" or \"先外\")..\"第\"..stage..\"步\",{x=xy[1],z=xy[2]},life) then\n        state.fixedKey=key\n    end\nend\n\ntop_cosmoArrow(2)\n",
				executeType = 2,
				mechanicTime = 1258.7,
				name = "P6 第二次天箭 - 职责八方",
				timeRange = true,
				timelineIndex = 242,
				timerEndOffset = 16.6,
				timerStartOffset = -5.6,
				uuid = "53fa7eaa-d786-3063-aa11-4fb2dc6ceeca",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideArrows=data.topGuideArrows or {}\ndata.topGuideArrows[2]={step=0}\nself.used=true\n",
							name = "动态指路",
							uuid = "c3857c83-c6d6-be80-a987-181b89ee49d2",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 1258.7,
				name = "P6 第2次天箭 - 波次初始化",
				timeRange = true,
				timelineIndex = 242,
				timerEndOffset = -6,
				timerStartOffset = -8,
				uuid = "d981c893-922c-6a48-885f-fe492c3e0955",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideArrows and data.topGuideArrows[2]\nif s and (not s.lastHit or TimeSince(s.lastHit)>1000) then\n    s.firstHit=s.firstHit or Now();s.lastHit=Now();s.step=s.step+1\n    d(\"[MuAI TOP] P6第2次天箭命中波次=\"..s.step)\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"134da919-558f-373f-8d3b-d9d1bceea0e0",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "5d213229-cd06-49e8-aa29-d909d377c905",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgOptionType = 3,
							eventArgType = 2,
							name = "机制技能",
							spellIDList = 
							{
								31651,
								31652,
							},
							uuid = "134da919-558f-373f-8d3b-d9d1bceea0e0",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 2,
				loop = true,
				mechanicTime = 1258.7,
				name = "P6 第2次天箭 - 命中波次接收",
				timeRange = true,
				timelineIndex = 242,
				timerEndOffset = 17,
				timerStartOffset = -6,
				uuid = "a15ab6d2-324c-8bff-9e9c-1703e55a18f3",
				version = 2.1,
			},
		},
	},
	[244] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "MuAiGuide.DirectTo(100, 113, 4000)\nself.used = true",
							uuid = "c8525169-da67-c1ff-8db3-1dea72a79015",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1271.9,
				name = "Go to C",
				timelineIndex = 244,
				uuid = "b771e6ec-429f-ac38-8650-ebb651efe123",
				version = 2.1,
			},
		},
	},
	[246] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "38009b30-8516-efa0-a9bf-0c6da6802ed0",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1272.2 or top_timer>=1280.2 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"79d4e805-1f8d-a3b7-bc1d-db6962a801c0\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"79d4e805-1f8d-a3b7-bc1d-db6962a801c0\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"79d4e805-1f8d-a3b7-bc1d-db6962a801c0\"\nlocal top_frame_name=\"P6 第二次波动炮 - C点挡枪\"\nlocal top_frame_stage=1272.2\nlocal top_frame_end=1280.2\nlocal top_frame_after=\"p6arrow2\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_wildCharge(round)\n    if not top_begin(\"P6 波动炮挡枪\",round==2 and 7900 or 7500) then return end\n    if round==2 and not (data.topGuideArrows and data.topGuideArrows[2] and data.topGuideArrows[2].complete) then\n        top_wait(\"等待第二次天箭实际末轮命中\") return\n    end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    -- This team's ST takes the front, MT follows, then the six-person group.\n    local pos={x=100,z=110}\n    if mine==2 then pos={x=100,z=106.5} elseif mine==3 then pos={x=100,z=105} end\n    if top_emit(\"C点挡枪职责\",pos,top_runtime.guideLifetime) then top_runtime.used=true end\nend\ntop_wildCharge(2)\n",
				executeType = 2,
				mechanicTime = 1278.2,
				name = "P6 第二次波动炮 - C点挡枪",
				timeRange = true,
				timelineIndex = 246,
				timerEndOffset = 2,
				timerStartOffset = -6,
				uuid = "79d4e805-1f8d-a3b7-bc1d-db6962a801c0",
				version = 2.1,
			},
		},
	},
	[248] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "MuAiGuide.DirectTo(100, 100, 5000)\nself.used = true",
							uuid = "e2367d1a-61a5-a7c6-b2a8-d38d5ca63d92",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1283.2,
				name = "Go to Mid",
				timelineIndex = 248,
				timerOffset = 3.6,
				uuid = "be8d6d5b-2aa7-4f81-9433-c2b573b0e078",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "8b8bed65-9fe9-a605-afc0-be0380c6db15",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1280.2 or top_timer>=1286.8 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"cb2fb68a-e915-68f3-884c-ca156c298929\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"cb2fb68a-e915-68f3-884c-ca156c298929\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"cb2fb68a-e915-68f3-884c-ca156c298929\"\nlocal top_frame_name=\"P6 闪光风 - 双T近远点\"\nlocal top_frame_stage=1280.2\nlocal top_frame_end=1286.8\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_autoAttacks()\n    if not top_begin(\"P6 闪光风双目标\",6500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=12256\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15725 and Argus.isEntityVisible(e) then boss=e;break end\n    end\n    if not boss then top_wait(\"阿尔法欧米茄实体未就绪\") return end\n    local tank\n    if boss.targetid==party[2].id then tank=2 elseif boss.targetid==party[3].id then tank=3\n    else top_wait(\"BOSS当前仇恨目标不是已分配坦克\") return end\n    local p={x=100,z=106}\n    if mine==tank then p={x=100,z=92}\n    elseif mine==2 or mine==3 then p={x=100,z=119} end\n    top_emit(mine==tank and \"当前目标坦克近点\" or ((mine==2 or mine==3) and \"另一坦克最远点\" or \"人群避开双T\"),p,1500)\nend\ntop_autoAttacks()\n",
				executeType = 2,
				mechanicTime = 1283.2,
				name = "P6 闪光风 - 双T近远点",
				timeRange = true,
				timelineIndex = 248,
				timerEndOffset = 3.6,
				timerStartOffset = -3,
				uuid = "cb2fb68a-e915-68f3-884c-ca156c298929",
				version = 2.1,
			},
		},
	},
	[251] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if data.p6exaspots == nil then data.p6exaspots = {} end\nlocal ent = TensorCore.mGetEntity(eventArgs.entityID)\nlocal heading = TensorCore.getHeadingToTarget(ent.pos, {x=100,y=0,z=100})\nlocal pos = TensorCore.getPosInDirection(ent.pos, heading, 9)\ntable.insert(data.p6exaspots,pos)\nself.used = true",
							conditions = 
							{
								
								{
									"abe7e47a-539c-7c8d-b900-6087d938f5eb",
									true,
								},
							},
							uuid = "62d4241e-4496-2690-81a4-db47bf3006e2",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							eventArgType = 2,
							eventSpellID = 31661,
							uuid = "abe7e47a-539c-7c8d-b900-6087d938f5eb",
							version = 5,
						},
					},
				},
				eventType = 3,
				loop = true,
				mechanicTime = 1291.7,
				name = "get exa pos",
				timeRange = true,
				timelineIndex = 251,
				timerEndOffset = 5,
				timerStartOffset = -15,
				uuid = "75c03b2f-dc71-a15d-8591-a9c58581a305",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local pos1 = data.p6exaspots[1]\nlocal pos2 = data.p6exaspots[2]\nlocal center = {x = 100,y=0,z=100}\nlocal cross = (pos1.x - 100) * (pos2.z-100) - (pos1.z-100) * (pos2.x-100)\nif cross > 0 then\n    pos1 = TensorCore.rotatePosAroundPos(center, pos1, math.pi/4+22.5/180*math.pi)\n    pos2 = TensorCore.rotatePosAroundPos(center, pos2, math.pi/4+22.5/180*math.pi)\nelse\n    pos1 = TensorCore.rotatePosAroundPos(center, pos1, -math.pi/4-22.5/180*math.pi)\n    pos2 = TensorCore.rotatePosAroundPos(center, pos2, -math.pi/4-22.5/180*math.pi)\nend\nlocal heading = TensorCore.getHeadingToTarget(pos1, pos2)\nlocal heading2 = TensorCore.getHeadingToTarget(center, pos1)\ndata.p6exaspots = nil\nself.used = true\n",
							conditions = 
							{
								
								{
									"40a4dcda-11dd-266a-b307-58516db08544",
									true,
								},
							},
							uuid = "61076d2b-444c-8043-9431-8e8e4ab4aaa6",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Lua",
							conditionLua = "return data.p6exaspots ~= nil and table.size(data.p6exaspots) == 4",
							uuid = "40a4dcda-11dd-266a-b307-58516db08544",
							version = 5,
						},
					},
				},
				mechanicTime = 1291.7,
				name = "draw arrow",
				timeRange = true,
				timelineIndex = 251,
				timerEndOffset = 5,
				timerStartOffset = -15,
				uuid = "e6bf254c-7e03-ad78-b9b3-2096df7c5adc",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "f8d6c1f8-1c5f-7aec-b4ae-f3b7123d1f09",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1285.7 or top_timer>=1309.3 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"6a139ff9-35fc-1c51-9a70-114ec7c78c11\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"6a139ff9-35fc-1c51-9a70-114ec7c78c11\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"6a139ff9-35fc-1c51-9a70-114ec7c78c11\"\nlocal top_frame_name=\"P6 第二次地火 - 六连黄圈\"\nlocal top_frame_stage=1285.7\nlocal top_frame_end=1309.3\nlocal top_frame_until=\"p6yellow2\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_aoes(ids)\n    local out={}\n    pulseAOEs=pulseAOEs or Argus.getCurrentAOEs() or {}\n    for _,a in pairs(pulseAOEs) do\n        if ids[a.aoeID] and a.x and a.z and a.startTime and a.duration then out[#out+1]=a end\n    end\n    table.sort(out,function(a,b)\n        if a.startTime==b.startTime then return (a.entityID or 0)<(b.entityID or 0) end\n        return a.startTime<b.startTime\n    end)\n    return out\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_angle(p, c)\n    c = c or {x=100,z=100}\n    return math.atan2(p.x-c.x,c.z-p.z) % (2*pi)\nend\nlocal function top_delta(a,b) return (a-b+pi)%(2*pi)-pi end\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_exaflare(round)\n    if not top_begin(\"P6 地火和六连黄圈第\"..round..\"次\",23500) then return end\n    data.topGuideP6Path=data.topGuideP6Path or {}\n    if not top_runtime.exaPlan then\n        local all=top_aoes({[31661]=true})\n        if #all~=4 then top_wait(\"本轮四个不同地火读条未齐\") return end\n        local seen={}\n        for _,a in ipairs(all) do\n            if not a.entityID or seen[a.entityID] then top_wait(\"地火实体尚未唯一确定\") return end\n            seen[a.entityID]=true\n        end\n        local a,b=top_angle({x=all[1].x,z=all[1].z}),top_angle({x=all[2].x,z=all[2].z})\n        local delta=top_delta(b,a)\n        if abs(abs(delta)-pi/4)>0.12 then top_wait(\"地火首两点夹角异常\") return end\n        local sign=delta>0 and 1 or -1\n        top_runtime.exaPlan={a=a-sign*3*pi/8,sign=sign}\n    end\n    local plan=top_runtime.exaPlan\n    if not top_runtime.fixedPuddleStart and top_timer>=1296.7-0.75 then\n        local groups={}\n        for _,a in ipairs(top_aoes({[31663]=true})) do\n            local group=groups[#groups]\n            if not group or a.startTime-group.t>350 then group={t=a.startTime,ids={},count=0};groups[#groups+1]=group end\n            if a.entityID and not group.ids[a.entityID] then group.ids[a.entityID]=true;group.count=group.count+1 end\n        end\n        for _,group in ipairs(groups) do\n            if group.count==8 then\n                local locked=top_timer-TimeSince(group.t)/1000\n                -- The unique first-puddle node disambiguates a late entry into a later group.\n                local index=math.floor((locked-1296.7)/2+0.5)\n                if index>=0 and index<=5 then\n                    top_runtime.fixedPuddleStart=locked-index*2\n                    break\n                end\n            end\n        end\n    end\n    local first=top_runtime.fixedPuddleStart\n    -- A 150ms margin covers the 94ms cumulative drift observed over all six locks.\n    local step=first and math.max(0,math.min(6,1+math.floor((top_timer-first-0.15)/2))) or 0\n    if not first and top_timer>=1296.7+0.75 then top_wait(\"首批黄圈锁定快照暂未就绪\") return end\n    data.topGuideP6Path[round]={step=step,a=plan.a,sign=plan.sign,updatedAt=Now()}\n    if step>=6 then top_runtime.used=true return end\n    if top_runtime.fixedPuddleStep==step and not top_runtime.guideWait then return end\n    local p={x=100,z=100}\n    if step>0 then p=top_point(plan.a+plan.sign*math.max(0,step-2)*pi/6,step==1 and 8 or 15) end\n    if top_emit(step==0 and \"场中引导首个黄圈\" or \"第\"..(step+1)..\"个黄圈\",p,1400) then\n        top_runtime.fixedPuddleStep=step\n    end\nend\n\ntop_exaflare(2)\n",
				executeType = 2,
				mechanicTime = 1291.7,
				name = "P6 第二次地火 - 六连黄圈",
				timeRange = true,
				timelineIndex = 251,
				timerEndOffset = 17.6,
				timerStartOffset = -6,
				uuid = "6a139ff9-35fc-1c51-9a70-114ec7c78c11",
				version = 2.1,
			},
		},
	},
	[258] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "17140528-3a9c-7621-99b7-499608050c70",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1307 or top_timer>=1313.6 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"1108a3b3-0675-0c04-a733-b8f3cc3e5806\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"1108a3b3-0675-0c04-a733-b8f3cc3e5806\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"1108a3b3-0675-0c04-a733-b8f3cc3e5806\"\nlocal top_frame_name=\"P6 第二次龙炎 - 双T和六人分摊\"\nlocal top_frame_stage=1307\nlocal top_frame_end=1313.6\nlocal top_frame_after=\"p6yellow2\"\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_casts(ids)\n    local out={}\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if e.pos and c and (ids[c.castingid] or ids[c.channelingid]) then out[#out+1]=e end\n    end\n    return out\nend\nlocal function top_recentCast(ids,age)\n    pulseEntities=pulseEntities or TensorCore.entityList(\"\") or {}\n    for _,e in pairs(pulseEntities) do\n        local c=e.castinginfo\n        if c and ids[c.lastcastid] and c.timesincecast and c.timesincecast>=0 and c.timesincecast<age then return e end\n    end\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_cosmoDive(round)\n    if not top_begin(\"P6 宇宙龙炎\",6500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss=top_casts({[31654]=true})[1] or top_recentCast({[31654]=true},3500)\n    if not boss then top_wait(\"宇宙龙炎读条未就绪\") return end\n    if not top_runtime.divePlan then\n        if round==1 then\n            top_runtime.divePlan={raid=top_point(5*pi/4,13),mt={x=100,z=94.5},st={x=107.5,z=100}}\n        else\n            local path=data.topGuideP6Path and data.topGuideP6Path[2]\n            if not path or path.step<6 or not path.updatedAt or TimeSince(path.updatedAt)>2500 then\n                top_wait(\"等待本轮第六黄圈及地火方向\") return\n            end\n            -- Continue 45 degrees beyond the sixth bait. Tanks exit to their\n            -- left/right while facing the boss, keeping both closer than the raid.\n            local a=path.a+path.sign*3*pi/4\n            top_runtime.divePlan={raid=top_point(a,13.5),mt=top_point(a+pi/8,4.5),st=top_point(a-7*pi/8,7.5)}\n        end\n    end\n    local p=mine==2 and top_runtime.divePlan.mt or mine==3 and top_runtime.divePlan.st or top_runtime.divePlan.raid\n    if top_emit(mine==2 and \"MT近点左出\" or mine==3 and \"ST近点右出\" or \"六人沿本轮方向分摊\",p,1700) then top_runtime.used=true end\nend\ntop_cosmoDive(2)\n",
				executeType = 2,
				mechanicTime = 1310,
				name = "P6 第二次龙炎 - 双T和六人分摊",
				timeRange = true,
				timelineIndex = 258,
				timerEndOffset = 3.6,
				timerStartOffset = -3,
				uuid = "1108a3b3-0675-0c04-a733-b8f3cc3e5806",
				version = 2.1,
			},
		},
	},
	[262] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "MuAiGuide.DirectTo(100, 100, 7000)\nself.used = true",
							uuid = "e2367d1a-61a5-a7c6-b2a8-d38d5ca63d92",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1320.1,
				name = "Go to Mid",
				timelineIndex = 262,
				timerOffset = 3.6,
				uuid = "5e652990-332e-d997-a888-8df68ff7e63c",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "3f659241-32ed-a738-b615-648895bbbe65",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1317.1 or top_timer>=1323.6999999999998 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"1e6a1544-9c77-41f4-8faa-a4162ccd9ef8\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"1e6a1544-9c77-41f4-8faa-a4162ccd9ef8\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"1e6a1544-9c77-41f4-8faa-a4162ccd9ef8\"\nlocal top_frame_name=\"P6 闪光风 - 双T近远点\"\nlocal top_frame_stage=1317.1\nlocal top_frame_end=1323.6999999999998\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_autoAttacks()\n    if not top_begin(\"P6 闪光风双目标\",6500) then return end\n    local party,reason,mine=top_party()\n    if not party then top_wait(reason) return end\n    local boss\n    for _,e in pairs(TensorCore.entityList(\"contentid=12256\") or {}) do\n        if e.pos and Argus.getEntityModel(e)==15725 and Argus.isEntityVisible(e) then boss=e;break end\n    end\n    if not boss then top_wait(\"阿尔法欧米茄实体未就绪\") return end\n    local tank\n    if boss.targetid==party[2].id then tank=2 elseif boss.targetid==party[3].id then tank=3\n    else top_wait(\"BOSS当前仇恨目标不是已分配坦克\") return end\n    local p={x=100,z=106}\n    if mine==tank then p={x=100,z=92}\n    elseif mine==2 or mine==3 then p={x=100,z=119} end\n    top_emit(mine==tank and \"当前目标坦克近点\" or ((mine==2 or mine==3) and \"另一坦克最远点\" or \"人群避开双T\"),p,1500)\nend\ntop_autoAttacks()\n",
				executeType = 2,
				mechanicTime = 1320.1,
				name = "P6 闪光风 - 双T近远点",
				timeRange = true,
				timelineIndex = 262,
				timerEndOffset = 3.6,
				timerStartOffset = -3,
				uuid = "1e6a1544-9c77-41f4-8faa-a4162ccd9ef8",
				version = 2.1,
			},
		},
	},
	[265] = 
	{
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local trState = data.MuAiGuideTopQueue_e5f68c78_d7f1901b\nlocal trTime = TensorReactions_CurrentTimer\nif not trState or (type(trTime) == \"number\" and type(trState.lastTimer) == \"number\" and trTime < trState.lastTimer - 0.5) then\n    trState = {}\n    data.MuAiGuideTopQueue_e5f68c78_d7f1901b = trState\nend\ntrState.lastTimer = trTime\n-- Resolve the current MuAi assignment in this mechanic's own action.\ntrState.waitStarted = trState.waitStarted or Now()\nlocal elapsed = TimeSince(trState.waitStarted)\nlocal drawTime = 4000 - elapsed\nif drawTime <= 0 then data.MuAiGuideTopQueue_e5f68c78_d7f1901b = nil; self.used = true; return end\nlocal player = TensorCore.mGetPlayer()\nlocal party = MuAiGuide.Party\nlocal slots = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal roles = {}\nlocal ready = type(party) == \"table\"\nif ready then\n    for index, slot in ipairs(slots) do\n        local member = party[slot]\n        local id = member and member.id\n        if type(id) ~= \"number\" or id <= 0 or roles[id] ~= nil then\n            ready = false\n            break\n        end\n        roles[id] = index\n    end\nend\nlocal groupPos = (ready and player and roles[player.id]) or nil\nif groupPos == nil then\n    if elapsed >= 2000 then\n        d(\"[MuAI TOP] 本次八方指路跳过: 当前八人职责未就绪\")\n        data.MuAiGuideTopQueue_e5f68c78_d7f1901b = nil; self.used = true\n    end\n    return\nend\nif groupPos == 1 then\n    MuAiGuide.DirectTo(87, 100, drawTime)      -- H1\nelseif groupPos == 2 then\n    MuAiGuide.DirectTo(90.8, 90.8, drawTime)   -- D3\nelseif groupPos == 3 then\n    MuAiGuide.DirectTo(113, 100, drawTime)     -- ST\nelseif groupPos == 4 then\n    MuAiGuide.DirectTo(90.8, 109.2, drawTime)  -- D1\nelseif groupPos == 5 then\n    MuAiGuide.DirectTo(109.2, 109.2, drawTime) -- D2\nelseif groupPos == 6 then\n    MuAiGuide.DirectTo(100, 87, drawTime)      -- MT\nelseif groupPos == 7 then\n    MuAiGuide.DirectTo(109.2, 90.8, drawTime)  -- D4\nelseif groupPos == 8 then\n    MuAiGuide.DirectTo(100, 113, drawTime)     -- H2\nend\ndata.MuAiGuideTopQueue_e5f68c78_d7f1901b = nil; self.used = true\n",
							uuid = "d7f1901b-dbd4-5511-b2fe-aaee9d390ba9",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				enabled = false,
				mechanicTime = 1331.6,
				name = "MTD3换位8方",
				timelineIndex = 265,
				uuid = "e5f68c78-e03e-19c2-a586-4bd71f0f315a",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "18268fb7-18cc-4de1-9efa-740453de939a",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				eventType = 12,
				execute = "-- Bounded immediate solver. Preserve state across fresh callback self instances.\nlocal top_timer=TensorReactions_CurrentTimer\nif type(top_timer)~=\"number\" or top_timer<1331.6 or top_timer>=1356.6999999999998 then return end\ndata.topLateSolvers=data.topLateSolvers or {}\nlocal top_runtime=data.topLateSolvers[\"111b1563-21ba-f268-9861-57ab933c6360\"]\nif not top_runtime or (top_runtime.lastTimer and top_timer<top_runtime.lastTimer-0.25) then\n    top_runtime={};data.topLateSolvers[\"111b1563-21ba-f268-9861-57ab933c6360\"]=top_runtime\nend\ntop_runtime.lastTimer=top_timer\nif top_runtime.used then return end\nlocal top_clock=Now()\nif top_runtime.pulseAt and top_clock>=top_runtime.pulseAt and top_clock-top_runtime.pulseAt<150 then return end\ntop_runtime.pulseAt=top_clock\nlocal top_frame_owner=\"111b1563-21ba-f268-9861-57ab933c6360\"\nlocal top_frame_name=\"P6 宇宙陨石 - 八方和核爆调整\"\nlocal top_frame_stage=1331.6\nlocal top_frame_end=1356.6999999999998\n-- Authoring source embedded in MuAi\\MuAiGuideTop by build.py, never loaded from disk in game.\n-- Geometry: compass radians, north=0, east=pi/2; Entity.pos.h uses the game basis.\n-- Strategy: local Moogle chart; P1 Pantokrator = fire chases stack / inside-out.\nlocal pi, abs, sin, cos, sqrt = math.pi, math.abs, math.sin, math.cos, math.sqrt\nlocal roleNames = {\"H1\", \"MT\", \"ST\", \"D1\", \"D2\", \"D3\", \"D4\", \"H2\"}\nlocal numberBuffs = {3004, 3005, 3006, 3451}\nlocal pulseAOEs, pulseEntities, pulseTethers\nlocal function top_begin(name, lifetime)\n    top_runtime.guideStarted=top_runtime.guideStarted or Now()\n    top_runtime.guideStartTimer=top_runtime.guideStartTimer or TensorReactions_CurrentTimer\n    top_runtime.guideName=name\n    top_runtime.guideLifetime=lifetime\n    local elapsed=(TensorReactions_CurrentTimer-top_runtime.guideStartTimer)*1000\n    if elapsed>=lifetime then\n        if top_runtime.guideWait then d(\"[MuAI TOP] \"..name..\" 结束等待: \"..top_runtime.guideWait) end\n        top_runtime.used=true\n        return false\n    end\n    pulseAOEs,pulseEntities,pulseTethers=nil,nil,nil\n    top_runtime.guidePulse=Now()\n    return true\nend\nlocal function top_party()\n    local p, list, ids = MuAiGuide.Party, {}, {}\n    local me = MuAiGuide.GetPlayer()\n    if not p or not me then return nil,\"MuAi职责未就绪\" end\n    local mine\n    for i, name in ipairs(roleNames) do\n        local id = p[name] and p[name].id\n        if type(id)~=\"number\" or id<=0 or ids[id] then return nil,\"MuAi八人职责不完整\" end\n        local e=TensorCore.mGetEntity(id)\n        if not e or not e.pos then return nil,\"队员实体暂不可用\" end\n        list[i],ids[id] = e,i\n        if me.id==id then mine=i end\n    end\n    if not mine then return nil,\"本人不在当前MuAi职责中\" end\n    return list,nil,mine,ids,me\nend\nlocal function top_wait(reason)\n    if top_runtime.guideWait~=reason then d(\"[MuAI TOP] \"..tostring(top_runtime.guideName)..\" 等待: \"..reason) end\n    if data.topMuAiFrameGuides then data.topMuAiFrameGuides[top_frame_owner]=nil end\n    top_runtime.guideWait=reason\nend\nlocal function top_point(a, r, c)\n    c = c or {x=100,z=100}\n    return {x=c.x+sin(a)*r,y=0,z=c.z-cos(a)*r}\nend\nlocal function top_eight(i,r,meteor)\n    if meteor then if i==2 then i=6 elseif i==6 then i=2 end end\n    return top_point(({3*pi/2,0,pi/2,5*pi/4,3*pi/4,7*pi/4,pi/4,pi})[i],r)\nend\nlocal function top_dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end\nlocal function top_copy(p) return {x=p.x,y=p.y or 0,z=p.z,h=p.h} end\nlocal function top_emit(key,p,life,delay)\n    if not p or type(p.x)~=\"number\" or type(p.z)~=\"number\" or p.x~=p.x or p.z~=p.z then\n        top_wait(\"落点无效\") return false\n    end\n    local timer=TensorReactions_CurrentTimer\n    if type(timer)~=\"number\" then top_wait(\"指路时间轴暂不可用\") return false end\n    local start=timer+(delay or 0)/1000\n    local finish=math.min(top_frame_end,(top_runtime.guideStartTimer or timer)+top_runtime.guideLifetime/1000)\n    if top_runtime.guideUntil then finish=math.min(finish,top_runtime.guideUntil) end\n    if life<=0 or finish<=start then return false end\n    if top_runtime.guideShapes then\n        for _,uuid in ipairs(top_runtime.guideShapes) do Argus.deleteTimedShape(uuid) end\n        top_runtime.guideShapes=nil\n    end\n    local changed=top_runtime.guideKey~=key or not top_runtime.guidePoint or top_dist(p,top_runtime.guidePoint)>1\n    data.topMuAiFrameGuides=data.topMuAiFrameGuides or {}\n    data.topMuAiFrameGuides[top_frame_owner]={owner=top_frame_owner,name=top_runtime.guideName,key=key,\n        point=top_copy(p),startTime=start,endTime=finish,stage=top_frame_stage,issued=timer,\n        after=top_frame_after,untilSignal=top_frame_until}\n    if changed then d(string.format(\"[MuAI TOP] %s %s -> %.3f,%.3f\",top_runtime.guideName,key,p.x,p.z)) end\n    top_runtime.guideKey,top_runtime.guidePoint=key,top_copy(p)\n    top_runtime.guideDrawAt,top_runtime.guideDrawLife=Now(),life\n    top_runtime.guideWait=nil\n    return true\nend\nlocal function top_match(players,points)\n    local n=#players\n    if n~=#points or n>8 then return nil end\n    local cost,path={[0]=0},{[0]={}}\n    for mask=0,2^n-1 do\n        if cost[mask] then\n            local row=#path[mask]+1\n            if row<=n then\n                for col=1,n do\n                    local bit=2^(col-1)\n                    if math.floor(mask/bit)%2==0 then\n                        local nextMask=mask+bit\n                        local value=cost[mask]+top_dist(players[row].pos,points[col].pos)\n                        if not cost[nextMask] or value<cost[nextMask] then\n                            local assign={}\n                            for i,v in ipairs(path[mask]) do assign[i]=v end\n                            assign[row]=col\n                            cost[nextMask],path[nextMask]=value,assign\n                        end\n                    end\n                end\n            end\n        end\n    end\n    return path[2^n-1]\nend\nlocal function top_meteor()\n    if not top_begin(\"P6 宇宙陨石\",25000) then return end\n    if not top_runtime.meteorMine then\n        local party,reason,mine=top_party()\n        if not party then top_wait(reason) return end\n        top_runtime.meteorMine=mine\n    end\n    local mine=top_runtime.meteorMine\n    local state=data.topGuideMeteor\n    if not state or not state.flares then top_wait(\"陨石点名窗口尚未建立\") return end\n    if not state.flareAt then\n        local dt=TimeSince(state.started)\n        local p=top_eight(mine,18,true)\n        if (mine==8 and dt>9000 and dt<14000) or (mine==1 and dt>=14000) then p={x=100,z=100} end\n        local key=p.x==100 and p.z==100 and \"治疗场中引导\" or \"八方陨石分散\"\n        if top_runtime.guideKey~=key or top_runtime.guideWait then top_emit(key,p,1200) end\n        return\n    end\n    local party,reason=top_party()\n    if not party then top_wait(reason) return end\n    local flareRoles={}\n    for i,e in ipairs(party) do if state.flares[e.id] then flareRoles[#flareRoles+1]=i end end\n    if #flareRoles~=3 then top_wait(\"三名核爆点名未齐\") return end\n    local isFlare,rank\n    for i,r in ipairs(flareRoles) do if r==mine then isFlare,rank=true,i end end\n    local rangeFlare=state.flares[party[6].id]==true\n    if isFlare then\n        if not top_runtime.flarePoints then\n            local players,roles,points={},{},{}\n            if rangeFlare then\n                top_runtime.flarePoints={[6]=top_point(0,19.3)}\n                for _,i in ipairs(flareRoles) do\n                    if i~=6 then players[#players+1]=party[i];roles[#roles+1]=i end\n                end\n                points={{pos=top_point(pi/2,19.3)},{pos=top_point(3*pi/2,19.3)}}\n            else\n                top_runtime.flarePoints={}\n                for _,i in ipairs(flareRoles) do players[#players+1]=party[i];roles[#roles+1]=i end\n                points={{pos=top_point(pi/2,19.3)},{pos=top_point(pi,19.3)},{pos=top_point(3*pi/2,19.3)}}\n            end\n            local assignment=top_match(players,points)\n            if not assignment then top_runtime.flarePoints=nil;top_wait(\"核爆就近分边未唯一确定\") return end\n            for j,i in ipairs(roles) do top_runtime.flarePoints[i]=points[assignment[j]].pos end\n        end\n        if top_emit(\"核爆就近分边\",top_runtime.flarePoints[mine],1400) then top_runtime.used=true end\n    else\n        if top_emit(\"无核爆分摊\",{x=100,z=rangeFlare and 114 or 86},1400) then top_runtime.used=true end\n    end\nend\ntop_meteor()\n",
				executeType = 2,
				mechanicTime = 1331.6,
				name = "P6 宇宙陨石 - 八方和核爆调整",
				timeRange = true,
				timelineIndex = 265,
				timerEndOffset = 25.1,
				uuid = "111b1563-21ba-f268-9861-57ab933c6360",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "data.topGuideMeteor={flares={},started=Now()}\nself.used=true\n",
							name = "动态指路",
							uuid = "fed56971-c3ef-edac-ba8b-fcf173847852",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				mechanicTime = 1331.6,
				name = "P6 宇宙陨石 - 点名初始化",
				timeRange = true,
				timelineIndex = 265,
				timerEndOffset = -1,
				timerStartOffset = -5,
				uuid = "e45a2f1e-7782-fd8e-83ad-3aa678343bc0",
				version = 2.1,
			},
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "local s=data.topGuideMeteor\nif s and not s.flares[eventArgs.entityID] then\n    s.flares[eventArgs.entityID]=true;s.flareAt=s.flareAt or Now()\n    local n=0;for _ in pairs(s.flares) do n=n+1 end\n    d(\"[MuAI TOP] P6陨石核爆接收: \"..n..\"/3\")\nend\nself.used=true\n",
							conditions = 
							{
								
								{
									"6c27ec49-db81-8a49-8dc3-206a1b6b31bf",
									true,
								},
							},
							name = "记录机制输入",
							uuid = "f0d27a55-60d5-a2a3-a5f0-1262d2b7ad30",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
					
					{
						data = 
						{
							category = "Event",
							dequeueIfLuaFalse = true,
							eventArgType = 3,
							markerIDList = 
							{
								346,
							},
							name = "机制标记",
							uuid = "6c27ec49-db81-8a49-8dc3-206a1b6b31bf",
							version = 5,
						},
					},
				},
				displayPath = "全机制动态指路",
				eventType = 4,
				loop = true,
				mechanicTime = 1331.6,
				name = "P6 宇宙陨石 - 三核爆接收",
				timeRange = true,
				timelineIndex = 265,
				timerEndOffset = 19,
				timerStartOffset = -2,
				uuid = "16b9d1b0-810f-e8d4-94eb-05f57e4bf6e4",
				version = 2.1,
			},
		},
	},
	[277] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "13809f8c-e6ad-aabb-87bf-993217b543f9",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if not MuAiGuide.DirectTo then return end\nif MuAiGuide.DirectTo(100,100,6000)==true then self.used=true end\n",
							name = "动态指路",
							uuid = "72f7ee43-db71-1d67-9afb-69952a675037",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				enabled = false,
				mechanicTime = 1366.7,
				name = "P6 第一次魔数集合",
				timeRange = true,
				timelineIndex = 277,
				timerEndOffset = -0.1,
				timerStartOffset = -6,
				uuid = "394542d8-5572-65f9-acc7-4de2711fb33b",
				version = 2.1,
			},
		},
	},
	[279] = 
	{
		
		{
			data = 
			{
				displayPath = "",
				name = "全机制动态指路",
				uuid = "34b609c0-6328-88d9-90d7-8e9d4d43578b",
			},
			objectType = "folder",
		},
		
		{
			data = 
			{
				actions = 
				{
					
					{
						data = 
						{
							aType = "Lua",
							actionLua = "if not MuAiGuide.DirectTo then return end\nif MuAiGuide.DirectTo(100,100,6000)==true then self.used=true end\n",
							name = "动态指路",
							uuid = "9f45ec2e-498d-b939-ba0c-f9ce41353782",
							version = 2.2,
						},
					},
				},
				conditions = 
				{
				},
				displayPath = "全机制动态指路",
				enabled = false,
				mechanicTime = 1382.8,
				name = "P6 第二次魔数集合",
				timeRange = true,
				timelineIndex = 279,
				timerEndOffset = -0.1,
				timerStartOffset = -6,
				uuid = "f6dd0cc2-6e4d-cec4-a0ab-083537ca6d4a",
				version = 2.1,
			},
		},
	},
	inheritedProfiles = 
	{
	},
	timelineName = "top",
	version = "1.0.3",
}



return tbl