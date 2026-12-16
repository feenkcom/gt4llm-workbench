"
I am the scheduler of a real workbench: every operation runs in its own background process, so that the UI and the MCP tools never wait for it.
"
Class {
	#name : 'GtLBackgroundScheduler',
	#superclass : 'GtLOperationScheduler',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'scheduling' }
GtLBackgroundScheduler >> newProcessFor: aBlock named: aString priority: aPriority [
	^ aBlock newProcess
		priority: aPriority;
		name: aString;
		yourself
]

{ #category : 'scheduling' }
GtLBackgroundScheduler >> schedule: anOperation [
	[ [ anOperation run ]
		on: Error
		do: [ :anError | anOperation failWith: anError ] ]
		forkAt: anOperation workSession workbench settings backgroundPriority
		named: 'GtL operation ' , anOperation label
]
