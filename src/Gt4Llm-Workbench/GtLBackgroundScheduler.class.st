"
I am the scheduler of a real workbench: every operation runs in a process of its own, so the UI and the MCP tools never wait for it.

The process runs at the operation environment's priority. An error that escapes the operation's steps and end ends it failed ({{gtMethod:GtLOperation>>#endFailedBy:}}) and stops there, so a failing operation never opens a debugger.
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
	"The operation runs in a process of its own at its environment's priority (the workbench's background priority), also an operation of the workbench target, which has no work session. Its steps and its end handle their errors; one that still escapes ends it failed (GtLOperation>>#endFailedBy:), and nothing escapes the process, so it never opens a debugger."

	[ [ anOperation run ]
		on: Error
		do: [ :anError | 
			[ anOperation endFailedBy: anError ]
				on: Error
				do: [ :aSecond | aSecond return: nil ].
			anError return: nil ] ]
		forkAt: anOperation environment priority
		named: 'GtL operation ' , anOperation label
]
