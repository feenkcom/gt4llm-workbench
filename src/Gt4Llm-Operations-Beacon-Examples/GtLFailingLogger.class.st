"
I am a Beacon logger that fails on every signal, for the examples that show that a failing logger never fails what emitted.

Started for {{gtClass:GtLSignal}}, I make each signal of an operation event fail, which its environment notes as an observer problem, and each signal an observer emits for its origin, which the observer notes as its own problem ({{gtMethod:GtLBeaconExamples>>#aFailingLoggerDoesNotFailTheOperation}}). The examples of the packages built on this one use me too.
"
Class {
	#name : 'GtLFailingLogger',
	#superclass : 'SignalLogger',
	#category : 'Gt4Llm-Operations-Beacon-Examples-Support',
	#package : 'Gt4Llm-Operations-Beacon-Examples',
	#tag : 'Support'
}

{ #category : 'logging' }
GtLFailingLogger >> nextPut: aSignal [
	self error: 'the logger fails'
]
