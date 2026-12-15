"
I am a scheduler that runs an operation at once in the caller's process; examples use me to run operations to their end.
"
Class {
	#name : 'GtLSynchronousScheduler',
	#superclass : 'GtLOperationScheduler',
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'scheduling' }
GtLSynchronousScheduler >> schedule: anOperation [
	anOperation run
]
