"
I am the scheduler that runs every operation and every piece of background work in a process of its own, so the caller (the UI, an MCP tool) never waits for it.

The workbench system has me ({{gtMethod:GtLWorkbenchSystem>>#scheduler}}); my processes run at my priority, the workbench's background priority. An error that escapes an operation's run ends it once, failed with its text, and is noted by its environment, in the workbench's monitor ({{gtMethod:GtLOperation>>#endFailedBy:}}); an error of background work rejects its promise. Nothing escapes my processes, so none opens a debugger or quits a headless image.
"
Class {
	#name : 'GtLForkingScheduler',
	#superclass : 'GtLOperationScheduler',
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'scheduling' }
GtLForkingScheduler >> backgroundProcessFor: aBlock named: aString [
	^ self newProcessFor: aBlock named: aString
]

{ #category : 'views' }
GtLForkingScheduler >> backgroundWorkText [
	^ 'in a process of its own'
]

{ #category : 'views' }
GtLForkingScheduler >> operationsRunText [
	^ 'each in a process of its own; the caller does not wait'
]

{ #category : 'printing' }
GtLForkingScheduler >> printOn: aStream [
	aStream nextPutAll: 'forking scheduler'
]

{ #category : 'scheduling' }
GtLForkingScheduler >> schedule: anOperation [
	"anOperation runs in a process of its own (run:)."

	(self
		newProcessFor: [ self run: anOperation ]
		named: 'GtL operation ' , anOperation label) resume
]
