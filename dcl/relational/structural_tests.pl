:- use_module(structural_fixture).
:- begin_tests(structure).
ring([[0,1],[1,2],[2,3],[3,4],[4,5],[0,5]]).
test(valid,[nondet]) :- ring(R),instantiate(shape(R,xor,0,xor,3),D,_),probe(D,0,0).
test(loop,[fail]) :- ring([_|T]),instantiate(shape([[1,1]|T],xor,0,xor,3),_,_).
test(dup,[fail]) :- ring([_|T]),instantiate(shape([[1,2]|T],xor,0,xor,3),_,_).
test(goal,[fail]) :- ring(R),instantiate(shape(R,call,0,xor,3),_,_).
test(range,[fail]) :- ring(R),instantiate(shape(R,xor,6,xor,3),_,_).
test(free,[fail]) :- ring(R),instantiate(shape(R,xor,0,_,3),_,_).
:- end_tests(structure).
