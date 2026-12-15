"
I stamp times. Waits do not use me: they use the waiter and real time.
"
Class {
	#name : 'GtLWorkbenchClock',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchClock >> now [
	^ DateAndTime now
]
