"
I am the scheduler that runs work in the caller's process: an operation runs to its end before its submit answers, and background work runs at once.

An operation environment has me unless it is given another scheduler ({{gtMethod:GtLOperationEnvironment>>#scheduler:}}): the agent image's startup runs its operation in the process that starts the image, and most examples check what an operation did on the next line. {{gtMethod:GtLOperationScheduler>>#promiseOf:named:}} answers a settled promise, so a then: block runs before it answers. An error that escapes an operation's run ends it failed, and does not reach its submitter ({{gtMethod:GtLOperationScheduler>>#run:}}).
"
Class {
	#name : 'GtLInlineScheduler',
	#superclass : 'GtLOperationScheduler',
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'views' }
GtLInlineScheduler >> operationsRunText [
	^ 'in the caller, which waits for their end'
]

{ #category : 'printing' }
GtLInlineScheduler >> printOn: aStream [
	aStream nextPutAll: 'inline scheduler'
]

{ #category : 'scheduling' }
GtLInlineScheduler >> schedule: anOperation [
	self run: anOperation
]
