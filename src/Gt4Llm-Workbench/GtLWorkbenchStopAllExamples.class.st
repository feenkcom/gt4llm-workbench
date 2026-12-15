"
I am the examples of Stop all: starting, unresponsive and busy work sessions and the agent of a crashed image are stopped, and the blocking form answers what is left from the monitor's probes.
"
Class {
	#name : 'GtLWorkbenchStopAllExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchStopAllExamples >> stopAllBlockingAnswersWhatIsLeft [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/client-13.3 Stop all (blocking, also the quit policy) is one object for every entry point: it cancels the operations in flight, shuts down every live work session and answers what is left, here the work session whose cancelled operation never ended'>
	| aWorkbench aBusy aRunning aScheduler theLeft |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 300 milliSeconds.
	aBusy := aWorkbench workSessions first.
	aRunning := aWorkbench workSessions last.
	aScheduler := aWorkbench environment scheduler.
	aWorkbench environment scheduler: GtLSteppedScheduler new.
	[ aBusy stopAgent ] ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aBusy queue current notNil.
	theLeft := aWorkbench stopAllBlocking.
	self assert: theLeft asArray equals: {aBusy}.
	self assert: aBusy queue current isCancelRequested.
	self assert: aRunning status state equals: GtLWorkSessionState stopped.
	^ theLeft
]

{ #category : 'examples' }
GtLWorkbenchStopAllExamples >> stopAllBlockingProbesInTheMonitor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 stop all (blocking) has the monitor probe in its own background processes, never in the caller, before it shuts down; it still stops a running work session'>
	| aWorkSession aWorkbench aScheduler theNames aProbe |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aScheduler := GtLRecordingScheduler new.
	aWorkbench environment scheduler: aScheduler.
	aWorkbench stopAllBlocking.
	theNames := aScheduler processNames.
	aProbe := 'GtL probe ' , aWorkSession name.
	self assert: (theNames includes: aProbe).
	self
		assert: (theNames indexOf: aProbe)
				< (theNames detectIndex: [ :each | each beginsWith: 'GtL operation' ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession imageProcess isNil.
	^ aWorkSession
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllStopsAStartingImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/rule-8 stop all (blocking) also stops an image that never reported ready, found from the installation lock the manager wrote for this work session'>
	| aWorkSession aRunner aStopAll |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner imageBehavior: #neverReady.
	aWorkSession imageController
		lockInstallationFor: (aRunner spawnDetached: aWorkSession imageCommand).
	aStopAll := (GtLStopAll workbench: aWorkSession workbench) run.
	self assert: aStopAll operations size equals: 1.
	self
		assert: aStopAll operations first isDone
		description: [ aStopAll operations first summary ].
	self assert: (aRunner processesOfKind: #image) isEmpty.
	self assert: aStopAll left isEmpty.
	^ aStopAll
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllStopsAnUnresponsiveImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/rule-7 stop all (blocking) also stops an unresponsive image: the channel quit fails, TERM, then KILL after the terminate timeout'>
	| aWorkSession aRunner aStopAll |
	aWorkSession := GtLWorkbenchExamples new unresponsiveImage.
	aRunner := aWorkSession environment processRunner.
	self assert: (aRunner processesOfKind: #image) size equals: 1.
	aStopAll := (GtLStopAll workbench: aWorkSession workbench) run.
	self assert: aStopAll operations size equals: 1.
	self
		assert: aStopAll operations first isDone
		description: [ aStopAll operations first summary ].
	self assert: (aRunner processesOfKind: #image) isEmpty.
	self assert: aStopAll left isEmpty.
	^ aStopAll
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllStopsTheAgentOfACrashedImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/client-6.6 stop all (blocking) also stops the agent of a crashed image'>
	| aWorkSession aRunner aStopAll |
	aWorkSession := GtLWorkbenchExamples new crashedImageWithLiveAgent.
	aRunner := aWorkSession environment processRunner.
	self assert: (aRunner processesOfKind: #agent) size equals: 1.
	aStopAll := (GtLStopAll workbench: aWorkSession workbench) run.
	self assert: aStopAll operations size equals: 1.
	self
		assert: aStopAll operations first isDone
		description: [ aStopAll operations first summary ].
	self assert: (aRunner processesOfKind: #agent) isEmpty.
	self assert: aStopAll left isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aStopAll
]

{ #category : 'examples - stop all' }
GtLWorkbenchStopAllExamples >> stopAllWithABusySessionSaysItCancelsThenStopsIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 agent-workbench/client-13.3 Stop all from the workbench menu, with an operation in flight on a session (stepped scheduler), says in its plan that it cancels that operation and then shuts the session down; after its Run no image or agent process is alive and nothing is left running'>
	| aWorkbench aBusy aScheduler aStepped anInFlight aStopAll theTexts aRunner |
	aWorkbench := GtLWorkbenchScripterExamples new workbenchWithTwoSessions.
	aWorkbench settings stopAllTimeout: 300 milliSeconds.
	aRunner := aWorkbench environment processRunner.
	aBusy := aWorkbench workSessions first.
	aScheduler := aWorkbench environment scheduler.
	aStepped := GtLSteppedScheduler new.
	aWorkbench environment scheduler: aStepped.
	[ anInFlight := aBusy stopAgent ]
		ensure: [ aWorkbench environment scheduler: aScheduler ].
	self assert: aBusy queue current == anInFlight.
	aStopAll := GtLStopAll workbench: aWorkbench.
	self assert: aStopAll isPlan.
	theTexts := aWorkbench workSessions
			collect: [ :each | aStopAll planTextFor: each ].
	self assert: theTexts first equals: 'cancels Stop agent, then shuts it down'.
	self assert: (theTexts last includesSubstring: 'Stop agent').
	aBusy announcer
		when: GtLWorkSessionChanged
		do: [ :anAnnouncement | 
			(anInFlight isCancelRequested and: [ aStepped pending includes: anInFlight ])
				ifTrue: [ aStepped runNext ] ]
		for: self.
	[ aStopAll runInBackground ] ensure: [ aBusy announcer unsubscribe: self ].
	self assert: anInFlight isCancelled description: [ anInFlight summary ].
	self assert: aStopAll isPlan not.
	self assert: aStopAll left isEmpty.
	self
		assert: (aWorkbench workSessions
				allSatisfy: [ :each | each status state = GtLWorkSessionState stopped ]).
	self assert: (aRunner processesOfKind: #image) isEmpty.
	self assert: (aRunner processesOfKind: #agent) isEmpty.
	^ aStopAll
]
