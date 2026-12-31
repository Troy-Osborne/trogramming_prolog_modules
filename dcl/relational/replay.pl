:- module(relational_replay,[export_profile/0,replay/0]).
:- use_module(declarations).
:- use_module(relations).
:- use_module('../dcl').
:- use_module('../bridge',[]).
:- use_module(library(http/json)).
export_profile :-
    findall(K-R,(law(K,D),bridge:emit(D,R)),Pairs),dict_create(Defs,defs,Pairs),
    findall(K-W,(topology(K,W),net(K,_)),Wires),
    findall(K-Encoded,(member(K-W,Wires),bridge:encode(W,Encoded)),Links),
    dict_create(Nets,nets,Links),
    json_write_dict(current_output,_{defs:Defs,net:[],topologies:Nets},[width(0)]).
pair(K,V,K-V).
get(Pairs,K,V) :- memberchk(K-V,Pairs).
step(K,I,S,N,O) :-
    ( law(K,D) ->
        advance(direct,D,tick,I,S,N,O,[]),advance(kernel,D,tick,I,S,N,O,[])
    ; net(K,Net),network_step(Net,I,S,N,[relay-[on-R],latch-[on-L]],[]),
      O=[relay-R,latch-L]
    ).
store(ordered_latch,P,[relay-cell([],[]),latch-cell(P,[])]) :- !.
store(delayed_latch,[bit-B,pending_set-P],[relay-cell([],[]),latch-cell([bit-B],[set-P])]) :- !.
store(_,P,P).
row(C,[Input,Expected,Output],S,N) :-
    maplist(pair,C.inputs,Input,I),once(step(C.law,I,S,N,O)),
    store(C.law,P,N),maplist(get(P),C.state,Expected),maplist(get(O),C.outputs,Output).
sequence(C,N) :-
    maplist(pair,C.state,C.initial,P),store(C.law,P,S),
    foldl(row(C),C.steps,S,_),length(C.steps,N).
bad(Sequences,Case) :-
    member(C,Sequences),C.law==Case.law,!,
    maplist(pair,C.state,Case.initial,P),store(C.law,P,S),
    length(Case.frame,M),length(Keys,M),append(Keys,_,C.inputs),
    maplist(pair,Keys,Case.frame,I),copy_term(S,Frozen),
    catch((step(C.law,I,S,N,O),fail),error(dcl(_),_),true),
    S==Frozen,var(N),var(O).
rejects(A) :- catch(\+ once(A),error(dcl(_),_),true).
structural(same_tick_cycle) :-
    law(latch,D),rejects(network_initial([a-instance(D,[set-now(a,on),clear-external(c)])],_)).
structural(two_unresolved_drivers) :-
    law(latch,D),rejects(network_initial([a-instance(D,[set-external(a),set-external(b),clear-external(c)])],_)).
structural(equal_rule_priorities) :-
    law(latch,component(Id,IO,S,P,T,_,E)),
    rejects(admit(component(Id,IO,S,P,T,rules([],[
        bit-cases([when(1,true,true),when(1,false,false)],old(bit))],
        [on-cases([],next(bit))]),E))).
structural(unknown_relation_role) :-
    profile(relay,profile(Id,IO,S,P,_)),
    rejects(relation_lower(profile(Id,IO,S,P,[rel(x,mystery,readout,out(on),true)]),_,_)).
structural(implicit_clock_conversion) :-
    profile(relay,profile(Id,io(_,O),S,P,R)),
    rejects(relation_lower(profile(Id,io([port(pulse,bool,unit,scalar,other,one)],O),S,P,R),_,_)).
structural(unauthorised_dynamic_edge_change) :-
    law(latch,D),
    rejects(network_lower([a-instance(D,[link(x,set,mutable_edge(a,on)),link(y,clear,external(c))])],_,_)).
struct_case(C) :- structural(C.id).
extras :-
    law(enabled_toggle,T),
    component_advance(T,tick,[pulse-true,enable-false],[bit-false],[bit-false],[on-false],[]),
    component_advance(T,tick,[pulse-true,enable-true],[bit-false],[bit-true],[on-true],[]),
    net(feedback,N),network_initial(N,S),
    network_step(N,[pulse-true,clear-false],S,V,[gated_relay-[on-true],latch-[on-true]],[]),
    network_step(N,[pulse-true,clear-false],V,_,[gated_relay-[on-false],latch-[on-true]],[]),
    T=component(Id,IO,Slots,Params,Time,Source,Effects),
    T2=component(id(enabled_toggle,2),IO,Slots,Params,Time,Source,Effects),
    Id=id(enabled_toggle,1),identity(T,A),identity(T2,B),A\==B,
    profile(enabled_toggle,P),relation_lower(P,T,witness(Rs,M)),
    memberchk(rel(toggle,mode,commit,slot(bit),_),Rs),verify_mapping(T,M).
replay :-
    json_read_dict(current_input,F,[value_string_as(atom)]),
    maplist(sequence,F.sequences,Counts),sum_list(Counts,Steps),
    maplist(bad(F.sequences),F.negative_cases),length(F.negative_cases,Bad),
    maplist(struct_case,F.structural_negatives),length(F.structural_negatives,Structural),extras,
    json_write_dict(current_output,_{steps:Steps,atomic_refusals:Bad,structural_refusals:Structural,
        controls:[enabled_toggle,delayed_feedback]},[width(0)]).
