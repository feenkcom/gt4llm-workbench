"
I am told every event of every operation of my environment.

Add me with {{gtMethod:GtLOperationEnvironment>>#addObserver:}} and override {{gtMethod:GtLOperationObserver>>#operation:appended:}}, the one message an observer must answer: any object that answers it can be added, so an observer that has another superclass, as the Beacon one, needs no subclass of me. I am optional, such as a log or a recorder in examples: the journal is no observer, the operation writes it itself. An observer that fails is recorded ({{gtMethod:GtLOperationEnvironment>>#observerProblems}}) and never changes the run.
"
Class {
	#name : 'GtLOperationObserver',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'observing' }
GtLOperationObserver >> operation: anOperation appended: anEvent [
]
