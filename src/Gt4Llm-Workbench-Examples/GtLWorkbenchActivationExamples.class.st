"
I test how a workbench starts and stops with its image: the activation at the image start, the lease that makes one workbench image the writer of a root, and the quit.

Each example makes its own activation ({{gtClass:GtLWorkbenchActivation}}) on a workbench of {{gtClass:GtLWorkbenchExamples}}, so the image's own workbench is never activated. They cover:
- at the image start the activation scans the descriptors, starts the monitor and finds the running image again ({{gtMethod:GtLWorkbenchActivationExamples>>#workbenchImageStartUpScansAndStartsTheMonitor}})
- every entry point that activates goes through {{gtMethod:GtLWorkbenchActivation>>#startUp}}, and an error of the start is noted in the monitor's errors, never raised ({{gtMethod:GtLWorkbenchActivationExamples>>#everyActivationEntryPointReachesStartUp}})
- a stale lease is taken over, and a lost lease refuses the next operation at once ({{gtMethod:GtLWorkbenchActivationExamples>>#lostLeaseStopsAdmitting}})
- a second workbench image on a held root does not activate, and a read-only one neither renames a work session nor marks the worlds of the holder's image
- an agent image manages no work sessions, whether its installation is a work session's or it was started with the descriptor's marker variable, as an image of an existing installation outside the session folder is ({{gtMethod:GtLWorkbenchActivationExamples>>#agentImageDoesNotManageSessions}})
- at the quit the running work sessions stay running, the lease is released also when Stop all fails, and the one-shot stop all at next quit stops them and is used up ({{gtMethod:GtLWorkbenchActivationExamples>>#quitWithOneShotOverrideStopsWorkSessions}})
- the activation is refused before anything starts on a GT whose gt4llm has no session reading layer, and for packages loaded without their baseline ({{gtMethod:GtLWorkbenchActivationExamples>>#olderGlamorousToolkitRefusesTheActivation}})
- the workbench packages load where the layer is missing, so that the activation can refuse with its text ({{gtMethod:GtLWorkbenchActivationExamples>>#workbenchNeedsNoLayerClassToLoad}})
- a Start card that no world shows rebinds to the activated workbench at once

{{gtExample:GtLWorkbenchActivationExamples>>#lostLeaseStopsAdmitting|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchActivationExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples - lease' }
GtLWorkbenchActivationExamples >> aLeaseWhoseHeartbeatIsNoTimeNamesNoLiveHolder [
	"A lease.lock whose heartbeat does not read as a time (written in part, or by another format) names no live holder, as one without a heartbeat does: reading it raises nothing, the workbench may write, and an acquire takes the lease over."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a workbench image that lost its lease (another workbench image took it while this one slept) refuses operations at once, before its next probe; it stops writing at once too: writes read the lease, not the state of the last probe'>
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench layout leaseFile parent ensureCreateDirectory.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'holderId' put: 'another-workbench-image';
				at: 'imageDirectory' put: '/elsewhere';
				at: 'heartbeat' put: 'not a time';
				yourself)
		toFile: aWorkbench layout leaseFile.
	self assert: aWorkbench mayWrite.
	self assert: aWorkbench lease acquire.
	self assert: aWorkbench lease state equals: #held.
	aWorkbench lease release.
	^ aWorkbench lease
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> aQuitCutDuringItsStopAllKeepsTheOneShotOverride [
	"The one-shot override Stop work sessions at the next quit only is used up only once Stop all has run: a quit cut while its Stop all runs (here Stop all fails; an image that dies there is cut the same way) leaves it on, in the settings and in settings.json, so the next quit stops the work sessions again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 the one-shot "stop all at next quit" stops agents and images, answers what is left (nothing), then is used up'>
	| aWorkSession aWorkbench anActivation anError |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkbench lease acquire.
	self
		assert: (aWorkbench writeSettings: {#stopAllAtNextQuit -> true} asDictionary) isNil.
	aWorkbench system
		poller: (GtLInterleavingConditionPoller
				clock: aWorkbench system clock
				atFirstWait: [ self error: 'Stop all failed' ]).
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	anError := [ anActivation shutDown.
		nil ] on: Error do: [ :each | each return: each messageText ].
	self assert: (anError includesSubstring: 'Stop all failed').
	self assert: aWorkbench settings stopAllAtNextQuit.
	self
		assert: ((GtLCanonicalJson readFile: aWorkbench layout settingsFile)
				at: 'stopAllAtNextQuit').
	^ anActivation
]

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> aStartCardOutsideAWorldRebindsAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/rule-13 a Start card that no world shows, kept by a saved image, rebinds to the activated workbench at once, so it never shows the workbench of an earlier start when it is shown again'>
	| aSavedWorkbench anActivatedWorkbench anAnnouncer aCard |
	aSavedWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anActivatedWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anAnnouncer := Announcer new.
	aCard := GtLStartCardElement new
			listenToActivationsOf: anAnnouncer;
			workbench: aSavedWorkbench.
	self assert: aCard isAttachedToSceneGraph not.
	anAnnouncer announce: (GtLWorkbenchActivated workbench: anActivatedWorkbench).
	self assert: aCard workbench == anActivatedWorkbench.
	self assert: (aCard query // #newSession) all size equals: 1.
	^ aCard
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> agentImageDoesNotManageSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.3 a session or worker image does not manage sessions unless its spec says so'>
	| aWorkSession anActivation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anActivation := GtLWorkbenchActivation
			workbench: (GtLWorkbench
					root: aWorkSession workbench layout root
					system: aWorkSession system)
			imageDirectory: aWorkSession installation directory.
	self assert: anActivation shouldManageSessions not.
	self assert: anActivation startUp not.
	self assert: anActivation workbench monitor isRunning not.
	self assert: anActivation workbench workSessions isEmpty.
	^ anActivation
]

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> everyActivationEntryPointReachesStartUp [
	"Every entry point that activates a workbench reaches GtLWorkbenchActivation>>#startUp, where the check that gt4llm has the session reading layer is, before anything starts. The senders in the workbench's packages (their examples left out) are exactly these: only startUp activates a workbench (activate, liftDeactivation); startUp is reached from the image start (activateAtImageStart, startUpNotingErrors) and from activatedWorkbench, which the Start card, the scripts (workbench, activate:, through activatedThrough:), the enablement and the workbench MCP tools service send. A new sender of any of them fails here until it is put in this chain."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 agent-workbench/client-11.3 agent-workbench/rule-19 every entry point activates a workbench through one method, GtLWorkbenchActivation>>#startUp'>
	| theSenders theExpected |
	theSenders := [ :aSelector | 
		((SystemNavigation default allSendersOf: aSelector)
			select: [ :each | 
				(GtLWorkbenchPackages packageNames includes: each package name)
					and: [ (each package name endsWith: '-Examples') not ] ])
			collect: [ :each | each printString ] ].
	theExpected := {#activate -> #('GtLWorkbenchActivation>>#startUp').
			#liftDeactivation -> #('GtLWorkbenchActivation>>#startUp').
			#startUp
				-> #('GtLWorkbenchActivation>>#activatedWorkbench' 'GtLWorkbenchActivation>>#startUpNotingErrors').
			#startUpNotingErrors -> #('GtLWorkbenchEnablement>>#activateAtImageStart').
			#activateAtImageStart -> #('GtLWorkbenchActivation class>>#startUp:').
			#activatedWorkbench
				-> #('GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCard' 'GtLWorkbenchActivation class>>#activatedThrough:' 'GtLWorkbenchEnablement>>#activatedWorkbench' 'GtLWorkbenchEnablement>>#enable' 'GtLWorkbenchMcpToolsService>>#startOnPort:').
			#activatedThrough:
				-> #('GtLWorkbenchActivation class>>#activate:' 'GtLWorkbenchActivation class>>#workbench')}.
	theExpected
		do: [ :anEdge | 
			self
				assert: (theSenders value: anEdge key) asSortedCollection asArray
				equals: anEdge value asSortedCollection asArray ].
	^ theExpected
]

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> existingInstallationKnowsItIsAnAgentImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.3 agent-workbench/client-1.5 the workbench image starts an agent image with a marker naming its descriptor; an image of an existing installation outside the session folder does not manage sessions'>
	| aWorkSession aCommand aPath anExisting anActivation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCommand := aWorkSession imageController imageCommand.
	aPath := aCommand environment at: GtLWorkSessionDescriptor markerVariable.
	self
		assert: aPath
		equals: (aWorkSession directory / GtLWorkSessionDescriptor fileName) fullName.
	anExisting := (aWorkSession workbench layout root parent / 'images'
			/ 'gt-dev042') ensureCreateDirectory.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkSession workbench
			imageDirectory: anExisting.
	anActivation
		environmentVariables: (Dictionary new
				at: GtLWorkSessionDescriptor markerVariable put: aPath;
				yourself).
	self assert: anActivation shouldManageSessions not.
	anActivation environmentVariables: Dictionary new.
	self assert: anActivation shouldManageSessions.
	^ anActivation
]

{ #category : 'examples - loading' }
GtLWorkbenchActivationExamples >> loadWithoutTheBaselineRefusesTheActivation [
	"The workbench's packages loaded without its baseline, as from Tonel folders that leave it out: every entry point refuses the activation and says to load the baseline, so the problem shows once, before a creation or a validation reads the packages from the baseline. Nothing starts: no lease, no monitor."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 the workbench''s packages loaded without its baseline BaselineOfGt4LlmWorkbench, which names them, are refused activation with the remedy: load the baseline'>
	| aWorkSession aWorkbench anActivation aRefusal aCard |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	anActivation := GtLFakeBaselineLessActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	self
		assert: (GtLWorkbenchActivation
				workbench: aWorkbench
				imageDirectory: aWorkbench layout root parent / 'workbench-image')
				missingBaselineReason isNil.
	aRefusal := [ GtLWorkbenchActivation activatedThrough: anActivation.
		nil ] on: GtLWorkbenchNotActivated do: [ :anError | anError messageText ].
	self
		assert: aRefusal
		equals: 'The Agent Workbench was loaded without its baseline BaselineOfGt4LlmWorkbenchLeftOutOfTheLoad: load it with the baseline, with Metacello or from the folder BaselineOfGt4LlmWorkbenchLeftOutOfTheLoad of the export.'.
	aCard := GtLStartCardElement
			newInHomeActivating: [ anActivation activatedWorkbench ].
	self
		assert: aCard shownNoteText
		equals: 'The workbench could not be activated: ' , aRefusal.
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench lease state equals: #notAcquired.
	^ aRefusal
]

{ #category : 'examples - lease' }
GtLWorkbenchActivationExamples >> lostLeaseStopsAdmitting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a workbench image that lost its lease (another workbench image took it while this one slept) refuses operations at once, before its next probe; it stops writing at once too: writes read the lease, not the state of the last probe'>
	| aWorkSession aWorkbench aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkbench lease acquire.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'holderId' put: 'another-workbench-image';
				at: 'imageDirectory' put: '/elsewhere';
				at: 'heartbeat' put: aWorkbench system now printString;
				yourself)
		toFile: aWorkbench layout leaseFile.
	self assert: aWorkbench lease state equals: #held.
	self assert: aWorkbench mayWrite not.
	aStart := aWorkSession startImage.
	self assert: aStart isRefused.
	self
		assert: (aStart summary
				includesSubstring: 'another GT image manages these work sessions').
	self assert: aWorkbench isReadOnly.
	self assert: aWorkbench lease state equals: #heldByAnother.
	^ aStart
]

{ #category : 'examples - older GT' }
GtLWorkbenchActivationExamples >> olderGlamorousToolkitRefusesTheActivation [
	"On a Glamorous Toolkit whose gt4llm has no session reading layer the workbench loads, and its activation is refused with the release it needs: at the image start the refusal is noted in the monitor's errors, a script gets it as the not-activated reason, and the Start card shows it. Nothing starts: no lease, no monitor."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 agent-workbench/client-11.1 the workbench loads into a GT whose gt4llm has no session reading layer (Gt4Llm-AgentSessions), and every entry point refuses its activation there with the GT release it needs'>
	| aWorkSession aWorkbench anActivation aRefusal aCard |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	anActivation := GtLFakeOlderGtActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	self
		assert: (GtLWorkbenchActivation
				workbench: aWorkbench
				imageDirectory: aWorkbench layout root parent / 'workbench-image')
				missingSessionLayerReason isNil.
	aRefusal := [ GtLWorkbenchActivation activatedThrough: anActivation.
		nil ] on: GtLWorkbenchNotActivated do: [ :anError | anError messageText ].
	self
		assert: aRefusal
		equals: 'The Agent Workbench needs ' , GtLWorkbenchActivation requiredGtRelease
				, ': this image''s gt4llm has no Gt4Llm-AgentSessions.'.
	[ self assert: anActivation startUpNotingErrors not ]
		ensure: [ aWorkbench monitor stop ].
	self
		assert: (aWorkbench monitor errors
				anySatisfy: [ :each | each value = ('startup: ' , aRefusal) ]).
	aCard := GtLStartCardElement
			newInHomeActivating: [ anActivation activatedWorkbench ].
	self
		assert: aCard shownNoteText
		equals: 'The workbench could not be activated: ' , aRefusal.
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench lease state equals: #notAcquired.
	^ aRefusal
]

{ #category : 'examples - older GT' }
GtLWorkbenchActivationExamples >> olderGt4LlmChatRefusesTheActivation [
	"On a Glamorous Toolkit whose gt4llm has the session reading layer but not the shared chat the workbench shows its Chat with, the activation is refused with what is missing and the release it needs; this image's gt4llm has all of it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 agent-workbench/client-11.1 the workbench loads into a GT whose gt4llm has no session reading layer (Gt4Llm-AgentSessions), and every entry point refuses its activation there with the GT release it needs'>
	<return: #ByteString>
	| aWorkSession aWorkbench aRefusal |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	self
		assert: (GtLWorkbenchActivation
				workbench: aWorkbench
				imageDirectory: aWorkbench layout root parent / 'workbench-image')
				missingSessionLayerReason isNil.
	aRefusal := (GtLFakeOlderGt4LlmActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image')
			missingSessionLayerReason.
	self
		assert: aRefusal
		equals: 'The Agent Workbench needs ' , GtLWorkbenchActivation requiredGtRelease
				, ': this image''s gt4llm lacks GtLSessionChatElement>>#aSelectorOfANewerGt4Llm.'.
	aWorkbench monitor stop.
	^ aRefusal
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> quitLeavesWorkSessionsRunning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 default shutdown policy: leave work sessions running (adopted at the next start)'>
	| aWorkSession anActivation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkSession workbench
			imageDirectory: aWorkSession workbench layout root parent / 'workbench-image'.
	self assert: anActivation shutDown isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	^ anActivation
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> quitReleasesTheLease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/client-11.2 quitting releases the lease, so the next workbench image acquires it at once'>
	| aWorkbench anActivation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	self assert: aWorkbench layout leaseFile exists.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	self assert: anActivation shutDown isEmpty.
	self assert: aWorkbench layout leaseFile exists not.
	self
		assert: (GtLWorkbench root: aWorkbench layout root system: aWorkbench system) lease
				acquire.
	^ anActivation
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> quitReleasesTheLeaseAlsoWhenStopAllFails [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 agent-workbench/client-11.2 the quit releases the lease also when its Stop all failed, so the next workbench image acquires it at once'>
	| aWorkSession aWorkbench anActivation anError |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkbench lease acquire.
	aWorkbench settings at: #stopAllAtNextQuit put: true.
	aWorkbench system
		poller: (GtLInterleavingConditionPoller
				clock: aWorkbench system clock
				atFirstWait: [ self error: 'Stop all failed' ]).
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	anError := [ anActivation shutDown.
		nil ] on: Error do: [ :each | each return: each messageText ].
	self assert: (anError includesSubstring: 'Stop all failed').
	self assert: aWorkbench layout leaseFile exists not.
	self
		assert: (GtLWorkbench root: aWorkbench layout root system: aWorkbench system) lease
				acquire.
	^ anActivation
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> quitWithOneShotOverrideStopsWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.2 the one-shot "stop all at next quit" stops agents and images, answers what is left (nothing), then is used up'>
	| aWorkSession anActivation aWorkbench theLeft |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench settings at: #stopAllAtNextQuit put: true.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	theLeft := anActivation shutDown.
	self assert: theLeft isEmpty.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	self
		assert: (aWorkSession system host processes processesOfKind: #agent) isEmpty.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkbench settings stopAllAtNextQuit not.
	self
		assert: ((GtLCanonicalJson readFile: aWorkbench layout settingsFile)
				at: 'stopAllAtNextQuit') not.
	^ theLeft
]

{ #category : 'examples - gates' }
GtLWorkbenchActivationExamples >> readOnlyWorkbenchImageNeverReTitlesTheHolderImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 only the lease holder changes things; a read-only workbench image neither renames a work session nor re-marks the worlds of the holder''s image'>
	| aSecond aScanned aChannel anAnswer |
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOnTheSameRootIsReadOnly.
	aScanned := aSecond workSessions first.
	aSecond monitor probe: aScanned.
	aChannel := aScanned imageController controlChannel.
	self assert: (aChannel notNil and: [ aChannel isVerified ]).
	anAnswer := (aScanned rename: 'Renamed by the reader') reason.
	aSecond monitor probe: aScanned.
	self assert: anAnswer equals: aSecond lease readOnlyReason.
	self assert: aScanned title equals: 'Fix the debugger'.
	self
		assert: (aChannel evaluations
				noneSatisfy: [ :each | each includesSubstring: 'GtLWorldMarking' ]).
	^ aScanned
]

{ #category : 'work sessions' }
GtLWorkbenchActivationExamples >> restartedWorkbenchImageAdoptsRunningImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-13 the list is built from the descriptor files; a running image is adopted after a workbench image restart; started by is persisted: an image this workbench started reads Running after a workbench image restart, not Running (adopted)'>
	| aWorkSession aSecondWorkbench aScanned |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aSecondWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aSecondWorkbench refresh.
	aScanned := aSecondWorkbench workSessionNamed: aWorkSession name.
	self assert: aScanned title equals: 'Fix the debugger'.
	self assert: aScanned spec jsonString equals: aWorkSession spec jsonString.
	self
		assert: (aScanned imageController identity
				isSameProcessAs: aWorkSession imageController identity).
	self assert: aScanned imageController imageProcess isStartedOutside not.
	self assert: aScanned status state equals: GtLWorkSessionState running.
	self assert: aScanned status agentState equals: #working.
	self assert: aScanned imageController controlChannel isVerified.
	^ aScanned
]

{ #category : 'examples - gates' }
GtLWorkbenchActivationExamples >> secondWorkbenchImageOnAHeldRootRefusesToActivate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 one workbench image per root; a second workbench image on a root whose lease a live workbench image holds refuses to activate, with the reason: it scans nothing and starts no monitor, and the holder keeps writing'>
	| aWorkSession aFirst aSecond isMonitoring |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aFirst := aWorkSession workbench.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbench
			root: aFirst layout root
			system: (aFirst system copy
					vmSessionId: 'vm-second';
					yourself).
	aSecond activate.
	isMonitoring := aSecond monitor isRunning.
	aSecond monitor stop.
	self assert: isMonitoring not.
	self assert: aSecond workSessions isEmpty.
	self
		assert: (aSecond monitor errors
				anySatisfy: [ :each | 
					each asString
						includesSubstring: 'not activated: another GT image manages these work sessions' ]).
	self assert: aFirst mayWrite.
	^ aSecond
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> staleLeaseIsTakenOver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 a lease whose heartbeat is stale is taken over; the old holder is read-only from its next renewal'>
	| aFirst aSecond |
	aFirst := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbench root: aFirst layout root system: aFirst system.
	self assert: aSecond lease acquire not.
	aFirst system clock advance: aFirst lease staleAfter + 1 second.
	self assert: aSecond lease acquire.
	self assert: aSecond isReadOnly not.
	aFirst lease renew.
	self assert: aFirst isReadOnly.
	^ aSecond lease
]

{ #category : 'examples' }
GtLWorkbenchActivationExamples >> startUpErrorIsNotedInTheMonitorErrors [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-9.1 agent-workbench/rule-5 an error of the startup activation never stops the image and is never swallowed: it is noted in the monitor''s errors'>
	| aFileSystem aWorkbench anActivation |
	aFileSystem := FileSystem memory.
	aFileSystem / 'workbench'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a file, not a folder' ].
	aWorkbench := GtLWorkbench
			root: aFileSystem / 'workbench'
			system: (GtLWorkbenchExamples new
					fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory).
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aFileSystem / 'workbench-image'.
	anActivation environmentVariables: Dictionary new.
	[ self assert: anActivation startUpNotingErrors not ]
		ensure: [ aWorkbench monitor stop ].
	self
		assert: (aWorkbench monitor errors
				anySatisfy: [ :each | each value beginsWith: 'startup: ' ]).
	^ aWorkbench monitor errors
]

{ #category : 'examples - activation' }
GtLWorkbenchActivationExamples >> workbenchImageStartUpScansAndStartsTheMonitor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.1 on startup the workbench image rebuilds the list from the descriptors and reconnects in the background'>
	| aWorkSession anActivation aWorkbench |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	[ self assert: anActivation startUp.
	self assert: aWorkbench monitor isRunning.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	self
		assert: ((GtLConditionPoller new
				pollInterval: 20 milliSeconds;
				yourself)
				waitUntil: [ (aWorkbench workSessionNamed: aWorkSession name) status state
						= GtLWorkSessionState running ]
				timeout: 3 seconds) ] ensure: [ aWorkbench monitor stop ].
	self
		assert: (aWorkbench workSessionNamed: aWorkSession name) imageController controlChannel
				isVerified.
	^ anActivation
]

{ #category : 'examples - older GT' }
GtLWorkbenchActivationExamples >> workbenchNeedsNoLayerClassToLoad [
	"The workbench loads on a GT whose gt4llm has no session reading layer, so that its activation can refuse with its text: no class definition of a package of BaselineOfGt4LlmWorkbench names a class of Gt4Llm-AgentSessions (as superclass, trait or shared pool), and no package extends one. Methods may name layer classes: they compile, and run only after the activation's check. Only the loaded packages of the baseline are read."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.5 the workbench''s packages load into a GT whose gt4llm has no session reading layer'>
	| thePackageNames theLayerNames theDefinitions theNamed |
	thePackageNames := ((BaselineOfGt4LlmWorkbench project version packages
			collect: [ :each | each name ])
			select: [ :each | (self packageOrganizer packageNamed: each ifAbsent: [ nil ]) notNil ])
			asArray.
	self assert: (thePackageNames includes: GtLWorkbench package name asString).
	theLayerNames := (GtLSessionEntryReader package definedClasses
			collect: [ :each | each name ]) asSet.
	theDefinitions := thePackageNames
			flatCollect: [ :each | (MCPackage named: each) snapshot definitions ].
	theNamed := OrderedCollection new.
	theDefinitions
		do: [ :each | 
			each isClassDefinition
				ifTrue: [ (theLayerNames includes: each superclassName)
						ifTrue: [ theNamed add: each className -> each superclassName ].
					(theLayerNames
						anySatisfy: [ :aName | 
							(each traitCompositionString includesSubstring: aName)
								or: [ each classTraitCompositionString includesSubstring: aName ] ])
						ifTrue: [ theNamed add: each className -> #trait ].
					(each sharedPoolsString substrings
						anySatisfy: [ :aName | theLayerNames includes: aName asSymbol ])
						ifTrue: [ theNamed add: each className -> #pool ] ].
			(each isMethodDefinition and: [ theLayerNames includes: each className ])
				ifTrue: [ theNamed add: each className -> each selector ] ].
	self assert: theNamed isEmpty.
	self
		assert: (theDefinitions select: [ :each | each isClassDefinition ]) size
		equals: (thePackageNames
				inject: 0
				into: [ :aSum :each | aSum + each asPackage definedClasses size ]).
	^ theNamed asArray
]
