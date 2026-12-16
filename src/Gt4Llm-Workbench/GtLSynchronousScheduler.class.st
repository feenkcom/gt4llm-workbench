"
I am a scheduler that runs an operation at once in the caller's process; examples use me to run operations to their end.
"
Class {
	#name : 'GtLSynchronousScheduler',
	#superclass : 'GtLOperationScheduler',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'scheduling' }
GtLSynchronousScheduler >> schedule: anOperation [
	anOperation run
]
