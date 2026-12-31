:- module(declarations,[law/2,net/2,profile/2,topology/2]).
:- use_module(relations).
:- use_module('../examples').

port(K-T,port(K,T,unit,scalar,tick,one)).
profile(Name,profile(id(Name,1),io(I,O),S,P,R)) :-
    declaration(Name,Inputs,Outputs,S,P,R),
    maplist(port,Inputs,I),maplist(port,Outputs,O).
law(existing_timer,D) :- example(timer,D).
law(latch,D) :- example(latch,D).
law(Name,D) :- profile(Name,P),relation_lower(P,D,_).

declaration(terminating_timer,[charge_count-i(0,2),reset-bool,veto-bool],
 [active-bool],[slot(remaining,i(0,5),0,activity)],[],
 [rel(countdown,accumulate,derive,derived(decayed,i(0,5)),clip(sub(old(remaining),1),0,5)),
  rel(recharge,modulate,derive,derived(candidate,i(0,5)),clip(add(ref(decayed),mul(2,in(charge_count))),0,5)),
  rel(terminate,terminate,commit,slot(remaining),choose(or(in(reset),in(veto)),0,ref(candidate))),
  rel(active,observe,readout,out(active),gt(next(remaining),0))]).

declaration(decaying_bias,[pulse-bool,magnitude-i(0,6),extend-i(0,4),reset-bool,veto-bool],
 [effective_bias-i(0,6)],[slot(bias,i(0,6),0,activity),slot(hold,i(0,4),0,activity)],[],
 [rel(decay_hold,accumulate,derive,derived(base,i(0,4)),clip(sub(old(hold),1),0,4)),
  rel(pulse_hold,accumulate,derive,derived(pulsed,i(0,6)),add(ref(base),choose(in(pulse),2,0))),
  rel(extend,modulate,derive,derived(duration,i(0,4)),
     clip(add(ref(pulsed),choose(or(in(pulse),gt(old(hold),0)),in(extend),0)),0,4)),
  rel(decay_bias,modulate,derive,derived(decayed,i(0,6)),
     choose(gt(ref(duration),0),old(bias),clip(sub(old(bias),1),0,6))),
  rel(magnitude,accumulate,derive,derived(amplitude,i(0,6)),
     clip(add(ref(decayed),choose(in(pulse),in(magnitude),0)),0,6)),
  rel(reset_hold,reset,commit,slot(hold),choose(in(reset),0,ref(duration))),
  rel(reset_bias,reset,commit,slot(bias),choose(in(reset),0,ref(amplitude))),
  rel(gate,veto,readout,out(effective_bias),choose(in(veto),0,next(bias)))]).

declaration(gated_relay,[pulse-bool,veto-bool],[on-bool],[],[],
 [rel(gate,veto,readout,out(on),and(in(pulse),negate(in(veto))))]).

declaration(relay,[pulse-bool],[on-bool],[],[],
 [rel(pass,propagate,readout,out(on),in(pulse))]).

% Added entirely by declaration using the same admission and lowering.
declaration(enabled_toggle,[pulse-bool,enable-bool],[on-bool],[slot(bit,bool,false,activity)],[],
 [rel(toggle,mode,commit,slot(bit),choose(and(in(pulse),in(enable)),negate(old(bit)),old(bit))),
  rel(observe,observe,readout,out(on),next(bit))]).

topology(ordered_latch,[relay-[link(pulse_in,pulse,external(pulse))],
 latch-[link(set_wire,set,now(relay,on)),link(clear_in,clear,external(clear))]]).
topology(delayed_latch,[relay-[link(pulse_in,pulse,external(pulse))],
 latch-[link(set_wire,set,delay(relay,on,false)),link(clear_in,clear,external(clear))]]).
topology(feedback,[gated_relay-[link(pulse_in,pulse,external(pulse)),
                               link(veto_wire,veto,delay(latch,on,false))],
 latch-[link(set_wire,set,now(gated_relay,on)),link(clear_in,clear,external(clear))]]).
net(Name,N) :-
    topology(Name,W),maplist(instance,W,Source),network_lower(Source,N,_).
instance(K-W,K-instance(D,W)) :- law(K,D).
