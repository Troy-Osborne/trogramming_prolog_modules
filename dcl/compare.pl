:- module(compare_dcl,[compare_forms/0]).
:- use_module(bridge).
:- use_module(dcl).
:- use_module(library(http/json)).

% Per-call admission is identical. Also measure execution alone on admitted plans.
compare_forms :-
    json_read_dict(current_input,Spec,[value_string_as(atom)]),
    C=Spec.comparison,C.cut==0,between(1,100,C.repeats),length(C.inputs,L),between(1,16,L),
    between(1,10,C.timer_repeats),
    findall(R,(workload(C,K,Xs),member(Mode,[direct,kernel]),bench(K,Mode,Xs,R)),Rows),
    length(Rows,12),json_write_dict(current_output,Rows,[width(0)]).
workload(C,K,Xs) :-
    member(K,C.forms),
    findall(case([x-X],[],[],[on-B]),
            (between(1,C.repeats,_),member(X,C.inputs),(X>0 -> B=true ; B=false)),Xs).
workload(C,K,Xs) :-
    member(K,C.timer_forms),
    findall(case([charge-A,reset-R,veto-V],[left-X],[left-Y],[on-B]),
            (between(1,C.timer_repeats,_),between(0,3,X),bit(A),bit(R),bit(V),
             (R=true -> Y=0 ; V=true -> Y=X ; A=true -> Y is min(3,X+2) ; Y is max(0,X-1)),
             (V=false,Y>0 -> B=true ; B=false)),Xs).
bit(false).
bit(true).
bench(K,Mode,Xs,Row) :-
    bridge:spec(K,D),lower(D,mapping(Source,Plan)),
    ( Mode==direct -> Program=Source ; Program=Plan ),
    D=component(_,_,_,[param(P,_,Value)],_,_,_),length(Xs,N),
    statistics(cputime,T0),
    forall(member(case(I,S,Next,O),Xs),advance(Mode,D,tick,I,S,Next,O,[])),
    statistics(cputime,T1),
    forall(member(case(I,S,Next,O),Xs),
           (once(dcl:execute(Program,env(I,S,[P-Value],[],[]),A,B)),A==Next,B==O)),
    statistics(cputime,T2),
    Public is T1-T0,Body is T2-T1,
    Row=_{source:K,mode:Mode,evaluations_per_pass:N,public_cpu_s:Public,body_cpu_s:Body}.
