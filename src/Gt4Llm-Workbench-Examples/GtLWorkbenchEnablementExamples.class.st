"
I test that the workbench is part of GT without being active until it is enabled, and what enabling and disabling it do ({{gtClass:GtLWorkbenchEnablement}}).

Each example makes an enablement of its own, on a workbench of {{gtClass:GtLWorkbenchExamples}}, with its own session manager and homes ({{gtMethod:GtLWorkbenchEnablementExamples>>#enablementOf:homes:}}), in place of the image's for the example's process only: the image's own workbench is never enabled ({{gtMethod:GtLWorkbenchEnablementExamples>>#theExampleEnablementIsTheExampleProcessOnly}}). They cover:
- a workbench that is not enabled has no file, no process, no lease, no Start card and no workbench MCP tools ({{gtMethod:GtLWorkbenchEnablementExamples>>#disabledWorkbenchShowsNoCardAndServesNoTools}})
- the startup handler does nothing while the workbench is not enabled, also when it is registered ({{gtMethod:GtLWorkbenchEnablementExamples>>#startupHandlerDoesNothingWhileDisabled}})
- enabling activates the lease, the scan, the monitor and the workbench MCP tools service; disabling applies the quit policy and deactivates, so the work sessions keep running ({{gtMethod:GtLWorkbenchEnablementExamples>>#enablingActivatesAndDisablingDeactivates}})
- a build script enables the workbench at the next start, and that image start activates it and shows the card
- a disable is refused while operations run, naming them, and disableStoppingOperations cancels them first ({{gtMethod:GtLWorkbenchEnablementExamples>>#disableIsRefusedWhileOperationsRun}})
- an enable is refused while a disabling runs, a second disable answers at once, and a disable that fails part way still deactivates the whole workbench
- a disabled workbench refuses to act, also for a tool still open or an operation admitted before, and says why
- enabling again while another workbench image took the lease says why the workbench is read-only
- the Start card appears and disappears with the enablement, and open tools show the deactivation
- the Coder toggle of {{gtClass:GtLWorkbenchActivation}} enables and disables in the background and opens why enabling failed
- the Enablement view says what each state means

{{gtExample:GtLWorkbenchEnablementExamples>>#disabledWorkbench|codeExpanded=false|previewExpanded=true|previewHeight=200}}

{{gtExample:GtLWorkbenchEnablementExamples>>#enabledAtTheNextStart|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchEnablementExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> aDisableThatFailsLeavesTheWorkbenchDeactivated [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 a disable that fails part way (here in the Stop all of the quit policy) shows its error, and the workbench is deactivated all the same, never half disabled: the lease is withdrawn and its file gone, the monitor stopped, nothing is admitted, and the next quit has nothing to release. Enable works again'>
	| aWorkSession aWorkbench anEnablement aPoller aDisabling |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	aPoller := aWorkbench system poller.
	[ anEnablement enable.
	aWorkbench settings at: #stopWorkSessionsOnQuit put: true.
	aWorkbench system
		poller: (GtLInterleavingConditionPoller
				clock: aWorkbench system clock
				atFirstWait: [ self error: 'Stop all failed' ]).
	aDisabling := (GtLWorkbenchDisabling of: anEnablement stoppingOperations: false)
			runInBackgroundThen: [ :each |  ];
			yourself.
	self assert: aDisabling state equals: #failed.
	self assert: (aDisabling stateText includesSubstring: 'Stop all failed').
	self assert: anEnablement isEnabled not.
	self assert: anEnablement isDisabling not.
	self assert: aWorkbench lease isWithdrawn.
	self assert: aWorkbench layout leaseFile exists not.
	self assert: aWorkbench monitor isRunning not.
	self
		assert: (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench)) isRefused.
	aWorkbench system poller: aPoller.
	self assert: anEnablement enable == aWorkbench.
	self assert: aWorkbench lease state equals: #held ]
		ensure: [ aWorkbench system poller: aPoller.
			aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aDisabling
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> aDisabledWorkbenchIsReadAgainWhenEnabled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.18 a disabled workbench holds nothing that is not on disk: enabled again, it reads its work sessions, their conversations and journals and its settings again, and its rows work'>
	^ self enableADisabledWorkbenchAfter: [ :anEnablement |  ]
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> aDisabledWorkbenchRefusesSettingsWithTheReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 after a disable, a settings change of an open Workbench tool, saving the settings and taking over Bedrock settings are refused with the reason, which says that the workbench is disabled and how to enable it, not with a lease explanation'>
	| aWorkbench anEnablement aSetting |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	aSetting := GtLWorkbenchSettings all
			detect: [ :each | each key = #maxRunningImages ].
	[ anEnablement
		enable;
		disable.
	self
		assert: (aWorkbench change: aSetting to: '9') reason
		equals: anEnablement disabledReason.
	self assert: aWorkbench saveSettings equals: anEnablement disabledReason.
	self
		assert: (aWorkbench useBedrockSettingsOf: GtLBedrockClaudeSetup new)
		equals: anEnablement disabledReason.
	self assert: aWorkbench readSettings maxRunningImages ~= 9 ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> aDisabledWorkbenchRefusesToAct [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 a disabled workbench refuses to act, also for a tool that is still open or an operation admitted before: create, the submissions, the image spawn, the activation and the monitor refuse with the reason; nothing new runs or is written, the work session keeps running, and the workbench announces its deactivation (GtLWorkbenchDeactivated). Enabling again lifts it'>
	| aWorkSession aWorkbench anEnablement theAnnouncements aCreate aShutdown theCommands aSpawnError |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	theAnnouncements := OrderedCollection new.
	aWorkbench announcer
		when: GtLWorkbenchDeactivated , GtLWorkbenchActivated
		do: [ :each | theAnnouncements add: each class ]
		for: self.
	[ anEnablement enable.
	anEnablement disable.
	theCommands := aWorkbench system host processes commands size.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isRefused.
	self assert: (aCreate summary includesSubstring: anEnablement disabledReason).
	aShutdown := aWorkSession shutdown.
	self assert: aShutdown isRefused.
	self assert: (aShutdown summary includesSubstring: anEnablement disabledReason).
	aSpawnError := [ aWorkbench checkImageStartAllowed ]
			on: Error
			do: [ :anError | anError messageText ].
	self assert: (aSpawnError includesSubstring: anEnablement disabledReason).
	aWorkbench activate.
	aWorkbench monitor start.
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench lease isWithdrawn.
	self assert: aWorkbench mayWrite not.
	self assert: aWorkbench workSessions size equals: 1.
	self assert: aWorkbench system host processes commands size equals: theCommands.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: theAnnouncements asArray
		equals: {GtLWorkbenchActivated.
				GtLWorkbenchDeactivated}.
	anEnablement enable.
	self assert: aWorkbench deactivationReason isNil.
	self assert: aWorkbench lease state equals: #held.
	self
		assert: (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench)) isDone ]
		ensure: [ aWorkbench announcer unsubscribe: self.
			aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> aRefusedReactivationSaysWhyTheWorkbenchIsReadOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 enabling again while another workbench image took the lease meanwhile is refused; the open Workbench tool and Work sessions card then say the same and no longer say the workbench is disabled: they give the reason it is read-only, and New session stays disabled'>
	| aWorkbench aSecond anEnablement aSecondEnablement aTool aCard aScripter |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOn: aWorkbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	aSecondEnablement := self enablementOf: aSecond homes: #().
	[ anEnablement enable.
	aTool := (GtLWorkbenchToolElement new workbench: aWorkbench) vExact: 400.
	aCard := (GtLStartCardElement newInHomeFor: aWorkbench) vExact: 300.
	aScripter := BlScripter new
			extent: 1200 @ 800;
			element: (BrVerticalPane new
					matchParent;
					addChildren: {aTool.
							aCard});
			yourself.
	aScripter pulseUntilReady.
	anEnablement disable.
	aScripter pulseUntilReady.
	self assert: (aTool noteText beginsWith: anEnablement disabledReason).
	aSecondEnablement enable.
	self assert: anEnablement enable == aWorkbench.
	aScripter pulseUntilReady.
	self assert: aWorkbench lease state equals: #heldByAnother.
	self assert: (aWorkbench readOnlyReason includesSubstring: 'another GT image').
	self assert: (aTool noteText beginsWith: aWorkbench readOnlyRefusal).
	self assert: (self noteOfCard: aCard) equals: aTool noteText.
	self assert: (aTool query // #newSession) anyOne isEnabled not.
	self assert: (aCard query // #newSession) anyOne isEnabled not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter ]
		ensure: [ {aWorkbench.
				aSecond}
				do: [ :each | 
					each monitor stop.
					each lease release ] ].
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> aWorkbenchDisabledBeforeTheImageWasSavedIsReadAgainWhenEnabled [
	"The image was saved and started again while the workbench was disabled: enabling resets the activation of that earlier VM session, and the workbench is still read again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.18 a disabled workbench holds nothing that is not on disk: enabled again, it reads its work sessions, their conversations and journals and its settings again, and its rows work'>
	^ self
		enableADisabledWorkbenchAfter: [ :anEnablement | anEnablement activation pretendMadeInAnEarlierSession ]
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> activationOf: aWorkbench [
	^ (GtLWorkbenchActivation
		workbench: aWorkbench
		imageDirectory: aWorkbench layout root parent / 'workbench-image')
		environmentVariables: Dictionary new;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> anActivationOfAnEarlierSessionIsResetAtEnable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 an activation saved while the workbench was disabled, when the startup handler did not run, is reset when the workbench is enabled in a later VM session: whether this is a session or a workbench image is decided with the image''s directory and environment of now, not the saved ones'>
	| anEnablement anActivation aWorkbench |
	anEnablement := self disabledWorkbench.
	anActivation := anEnablement activation.
	aWorkbench := anActivation workbench.
	[ anEnablement
		enable;
		disable.
	anActivation pretendMadeInAnEarlierSession.
	self assert: anActivation isFromAnEarlierSession.
	anEnablement enable.
	self assert: anActivation isFromAnEarlierSession not.
	self assert: anActivation imageDirectory equals: Smalltalk imageDirectory.
	self assert: aWorkbench lease isWithdrawn not ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ anActivation
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> assertNothingChangedFor: anEnablement since: theEntries [
	| aWorkbench |
	aWorkbench := anEnablement activation workbench.
	self
		assert: (aWorkbench layout root fileSystem root allChildren
				collect: [ :each | each fullName ]) asArray
		equals: theEntries.
	self assert: aWorkbench layout root exists not.
	self assert: aWorkbench system host processes commands isEmpty.
	self assert: aWorkbench system portProbe connections isEmpty.
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench lease state equals: #notAcquired
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> classActionTogglesTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 a user enables and disables the workbench from the UI with the toggle of GtLWorkbenchActivation in the Coder, whose label says the state (Workbench enabled, Workbench disabled). Both run in the background, so that the UI process never waits for the activation or the quit policy: while they run the toggle says so and cannot be clicked; a disabling then opens what it left running'>
	| anEnablement aWorkbench aScheduler aToggle aScripter theSpawned |
	anEnablement := self disabledWorkbench.
	aWorkbench := anEnablement activation workbench.
	aScheduler := GtLDeferringScheduler new.
	aWorkbench system scheduler: aScheduler.
	theSpawned := OrderedCollection new.
	GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ [ aToggle := (GtLWorkbenchActivation
					gtEnabledToggleFor: GtPhlowAction noAction)
					asElement: [ :anElement | anElement ]
					withHostElement: BlElement new.
			aToggle
				when: GtPhlowObjectToSpawn
				do: [ :anEvent | theSpawned add: anEvent object ].
			self assert: aToggle isActivated not.
			self assert: aToggle label asString equals: 'Workbench disabled'.
			aScripter := BlScripter new
					element: aToggle;
					yourself.
			aScripter pulseUntilReady.
			aScripter
				clickStep: [ :aStep | 
					aStep
						label: 'Turn the workbench on';
						onSelf ].
			self assert: aToggle label asString equals: 'Enabling the workbench…'.
			self assert: aToggle isEnabled not.
			self assert: anEnablement isEnabled not.
			aScheduler runPending.
			aScripter pulseUntilReady.
			self assert: anEnablement isEnabled.
			self assert: aWorkbench monitor isRunning.
			self assert: aToggle label asString equals: 'Workbench enabled'.
			self assert: aToggle isEnabled.
			self assert: aToggle isActivated.
			self assert: theSpawned isEmpty.
			aScripter
				clickStep: [ :aStep | 
					aStep
						label: 'Turn the workbench off';
						onSelf ].
			self assert: aToggle label asString equals: 'Disabling the workbench…'.
			self assert: aToggle isEnabled not.
			self assert: anEnablement isEnabled.
			aScheduler runPending.
			aScripter pulseUntilReady.
			self assert: anEnablement isEnabled not.
			self assert: aWorkbench monitor isRunning not.
			self assert: aWorkbench lease isWithdrawn.
			self assert: aToggle label asString equals: 'Workbench disabled'.
			self assert: aToggle isEnabled.
			self assert: aToggle isActivated not.
			self assert: theSpawned size equals: 1.
			self assert: theSpawned first state equals: #disabled.
			self assert: theSpawned first left isEmpty ]
				ensure: [ aWorkbench monitor stop.
					aWorkbench lease release ] ].
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> disableIsRefusedWhileAWorkbenchOperationRuns [
	"A change of a setting holds the workbench target: disable is refused and names it, as for a work session's operation; disableStoppingOperations cancels it first."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 disable is refused while operations run, naming them, and the workbench stays enabled and active; disableStoppingOperations cancels them first, then disables'>
	| aWorkbench anEnablement aScheduler aRefusal anOperation |
	aWorkbench := GtLWorkbenchExamples new request workbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	aScheduler := aWorkbench system scheduler.
	[ anEnablement enable.
	aWorkbench system scheduler: GtLSteppedScheduler new.
	self
		assert: (aWorkbench
				change: (GtLWorkbenchSettings named: #monitorPeriod ifNone: [ nil ])
				to: '7') isEnded not.
	anOperation := aWorkbench workbenchOperationInFlight.
	self assert: anOperation notNil.
	aRefusal := [ anEnablement disable.
		nil ] on: GtLWorkbenchDisableRefused do: [ :anError | anError ].
	self assert: aRefusal operations asArray equals: {anOperation}.
	self
		assert: (aRefusal messageText includesSubstring: anOperation label , ' of the workbench').
	self assert: anEnablement isEnabled.
	anEnablement disableStoppingOperations.
	self assert: anOperation isCancelRequested.
	self assert: anEnablement isEnabled not ]
		ensure: [ aWorkbench system scheduler: aScheduler.
			aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aRefusal
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> disableIsRefusedWhileOperationsRun [
	"disableStoppingOperations cancels the operations and waits for them within the Stop all timeout. One that did not end by then (here its process has not run yet) runs after the lease is withdrawn: this image no longer writes its journals, so it writes nothing more and is abandoned."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 disable is refused while operations run, naming them, and the workbench stays enabled and active; disableStoppingOperations cancels them first, then disables'>
	| aWorkSession aWorkbench anEnablement aScheduler aRefusal anOperation aDisabling |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	aScheduler := aWorkbench system scheduler.
	[ anEnablement enable.
	aWorkbench system scheduler: GtLSteppedScheduler new.
	aWorkSession stopAgent.
	anOperation := aWorkSession submissions current.
	self assert: anOperation notNil.
	aRefusal := [ anEnablement disable.
		nil ] on: GtLWorkbenchDisableRefused do: [ :anError | anError ].
	self assert: aRefusal operations asArray equals: {anOperation}.
	self assert: (aRefusal messageText includesSubstring: anOperation label).
	self assert: anEnablement isEnabled.
	self assert: aWorkbench monitor isRunning.
	aDisabling := (GtLWorkbenchDisabling of: anEnablement stoppingOperations: false)
			run;
			yourself.
	self assert: aDisabling state equals: #refused.
	self assert: anEnablement isEnabled.
	anEnablement disableStoppingOperations.
	self assert: anOperation isCancelRequested.
	self assert: anEnablement isEnabled not.
	self assert: aWorkbench lease isWithdrawn.
	aWorkbench system scheduler runNext.
	self assert: anOperation state equals: #abandoned ]
		ensure: [ aWorkbench system scheduler: aScheduler.
			aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aDisabling
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> disabledWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the workbench is not enabled until enable: the setting is off and the startup handler is not registered'>
	| anEnablement |
	anEnablement := self
			enablementOf: GtLWorkbenchExamples new memoryWorkbench
			homes: #().
	self assert: anEnablement isEnabled not.
	self
		assert: (anEnablement sessionManager hasRegistered: GtLWorkbenchActivation name) not.
	self assert: anEnablement activatedWorkbench isNil.
	^ anEnablement
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> disabledWorkbenchShowsNoCardAndServesNoTools [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 while the workbench is not enabled, GT''s Start section drops its card (an absent card, empty, never a deprecated GtEmptyHomeCard), and neither the workbench MCP tools nor the workbench MCP tools service activate it: they give the reason of the gate, which says how to enable it. Nothing is created, run, held or probed'>
	| anEnablement aWorkbench theEntries aServer aCard |
	anEnablement := self disabledWorkbench.
	aWorkbench := anEnablement activation workbench.
	theEntries := self entriesOf: anEnablement.
	aServer := GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService server: aServer.
	[ GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ aCard := GtHomeMultiCardGetStartedSection new gtLWorkbenchCard.
			self assert: aCard isEmpty.
			self assert: aCard asElement hasChildren not.
			self
				assert: (GtHomeMultiCardGetStartedSection new cards
						noneSatisfy: [ :each | each isEmpty ]).
			self assert: (GtLWorkbenchActivation entryGateOf: aWorkbench) == anEnablement.
			self
				assert: ([ GtLListWorkSessionsTool new workbench ]
						on: Error
						do: [ :anError | anError messageText ])
				equals: anEnablement notActivatedReason.
			self
				assert: ([ aWorkbench workbenchMcpToolsService startOnPort: 8399 ]
						on: Error
						do: [ :anError | anError messageText ])
				equals: anEnablement notActivatedReason , '; no workbench MCP tools are served' ] ]
		ensure: [ aWorkbench monitor stop ].
	self
		assert: anEnablement notActivatedReason
		equals: anEnablement disabledReason.
	self
		assert: (anEnablement disabledReason includesSubstring: 'GtLWorkbenchActivation enable').
	self assert: aServer isRunning not.
	self assertNothingChangedFor: anEnablement since: theEntries.
	^ aCard
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> disablingTwiceAnswersAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 disabling a workbench that is already disabled and deactivated answers at once, also with stop on quit set: no quit policy, no shutdown, no probe of the work sessions or the ports'>
	| aWorkSession aWorkbench anEnablement theHistory theConnections theCommands |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	[ anEnablement
		enable;
		disable.
	aWorkbench settings at: #stopWorkSessionsOnQuit put: true.
	theHistory := aWorkSession submissions history size.
	theConnections := aWorkbench system portProbe connections size.
	theCommands := aWorkbench system host processes commands size.
	self assert: anEnablement disable isEmpty.
	self assert: anEnablement disableStoppingOperations isEmpty.
	self assert: aWorkSession submissions history size equals: theHistory.
	self
		assert: aWorkbench system portProbe connections size
		equals: theConnections.
	self assert: aWorkbench system host processes commands size equals: theCommands.
	self assert: aWorkSession status state equals: GtLWorkSessionState running ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ anEnablement
]

{ #category : 'examples - support' }
GtLWorkbenchEnablementExamples >> enableADisabledWorkbenchAfter: aBlock [
	"A workbench made, enabled and disabled with a work session, its conversation and settings. aBlock gets the enablement before it enables the workbench again; the workbench reads its folder again then."

	| aWorkSession aWorkbench anEnablement aRow theErrors aScripter anAgentState |
	aWorkSession := GtLWorkbenchExamples new workSessionWithConversation.
	aWorkbench := aWorkSession workbench.
	aWorkbench settings
		at: GtLClaudeCodeAgentKind setupTypesSettingKey
		put: #(#none #bedrock).
	self assert: aWorkbench saveSettings isNil.
	anAgentState := aWorkSession status agentState.
	anEnablement := GtLWorkbenchEnablementExamples new
			enablementOf: aWorkbench
			homes: #().
	[ anEnablement
		enable;
		disable.
	aBlock value: anEnablement.
	self assert: anEnablement enable == aWorkbench.
	aRow := aWorkbench workSessions
			detect: [ :each | each name = aWorkSession name ].
	self assert: aRow ~~ aWorkSession.
	self assert: aRow journal problems isEmpty.
	theErrors := aWorkbench monitor errors size.
	aWorkbench monitor tick.
	self assert: aWorkbench monitor errors size equals: theErrors.
	self assert: aRow status agentState equals: anAgentState.
	self assert: aRow chat nowText equals: 'running gt-image: examplesInClassesRun'.
	aScripter := BlScripter new
			extent: 600 @ 60;
			element: (GtLWorkSessionRowElement new workSession: aRow);
			yourself.
	aScripter pulseUntilReady.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	self assert: aWorkbench saveSettings isNil.
	self
		assert: (aWorkbench readSettings setupTypesOf: GtLClaudeCodeAgentKind)
		equals: #(#none #bedrock) ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aRow
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> enableIsRefusedWhileADisablingRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 while a disabling runs (its quit policy may stop every work session for minutes), enable is refused with the reason instead of waited for, and the Coder toggle says the disabling still runs; the workbench admits nothing new meanwhile, only the shutdowns of the quit policy. The Enablement view says it is being disabled. The disabling then ends disabled and deactivated, and enable works again'>
	| aWorkSession aWorkbench anEnablement aPoller anEnableRefusal aCreate aToggle theRowsInTheWindow |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	aPoller := aWorkbench system poller.
	aToggle := BrToggle new.
	[ anEnablement enable.
	aWorkbench settings at: #stopWorkSessionsOnQuit put: true.
	aWorkbench system
		poller: (GtLInterleavingConditionPoller
				clock: aWorkbench system clock
				atFirstWait: [ theRowsInTheWindow := self rowsOf: anEnablement.
					anEnableRefusal := [ anEnablement enable.
						nil ]
							on: GtLWorkbenchEnablementBusy
							do: [ :aRefusal | aRefusal messageText ].
					aCreate := aWorkbench
							create: (GtLWorkbenchExamples new requestIn: aWorkbench).
					GtLWorkbenchActivation
						useEnablement: anEnablement
						during: [ GtLWorkbenchActivation enableFromToggle: aToggle ] ]).
	anEnablement disable.
	self assert: anEnableRefusal equals: GtLWorkbenchEnablementBusy new messageText.
	self assert: (theRowsInTheWindow at: 'Setting') equals: 'being disabled'.
	self assert: ((theRowsInTheWindow at: 'Workbench') endsWith: anEnableRefusal).
	self assert: aCreate isRefused.
	self assert: (aCreate summary includesSubstring: 'being disabled').
	self assert: aToggle label asString equals: 'Disabling the workbench…'.
	self assert: aToggle isActivated not.
	self assert: anEnablement isEnabled not.
	self assert: aWorkbench lease isWithdrawn.
	self assert: aWorkbench workSessions size equals: 1.
	self
		assert: (aWorkSession submissions history
				anySatisfy: [ :each | each kindKey = #shutdown and: [ each isDone ] ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aWorkbench system poller: aPoller.
	self assert: anEnablement enable == aWorkbench.
	self assert: aWorkbench lease state equals: #held ]
		ensure: [ aWorkbench system poller: aPoller.
			aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> enabledAtTheNextStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 a build script enables the workbench at the next start (enableAtNextStart): the setting is on and the startup handler registered, but until the image starts again nothing is offered or activated: no Start card, and the tools give that reason'>
	| anEnablement aWorkbench |
	anEnablement := self disabledWorkbench.
	aWorkbench := anEnablement activation workbench.
	anEnablement enableAtNextStart.
	self assert: anEnablement isEnabled.
	self
		assert: (anEnablement sessionManager hasRegistered: GtLWorkbenchActivation name).
	self assert: anEnablement activatedWorkbench isNil.
	GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ self assert: GtHomeMultiCardGetStartedSection new gtLWorkbenchCard isEmpty.
			self
				assert: ([ GtLListWorkSessionsTool new workbench ]
						on: Error
						do: [ :anError | anError messageText ])
				equals: anEnablement notActivatedReason ].
	self assert: anEnablement notActivatedReason ~= anEnablement disabledReason.
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench layout root exists not.
	^ anEnablement
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> enabledWorkbenchNotYetActive [
	"Enabled at the next start, in that next start before the startup handler ran: the card is offered and nothing is activated yet."

	^ self disabledWorkbench
		enableAtNextStart;
		pretendANewSession;
		yourself
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> enablementOf: aWorkbench homes: aCollection [
	^ GtLWorkbenchEnablement
		activation: (self activationOf: aWorkbench)
		sessionManager: SessionManager new
		homes: aCollection
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> enablementViewSaysWhatEachStateMeans [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the Enablement view (a class view of GtLWorkbenchActivation) says in each state whether the workbench is enabled, what the startup handler does, whether the workbench is active and why not, and whether the Start card is offered: not enabled, enabled at the next start, active, and disabled after it ran. The view renders'>
	| anEnablement aWorkbench theRows aView aScripter |
	anEnablement := self disabledWorkbench.
	aWorkbench := anEnablement activation workbench.
	theRows := self rowsOf: anEnablement.
	self
		assert: ((theRows at: 'Setting') includesSubstring: 'GtLWorkbenchActivation enable').
	self assert: (theRows at: 'Startup handler') equals: 'not registered'.
	self
		assert: ((theRows at: 'Workbench') includesSubstring: anEnablement disabledReason).
	self assert: (theRows at: 'Start card') equals: 'not offered'.
	anEnablement sessionManager registerUserClassNamed: GtLWorkbenchActivation name.
	self
		assert: (((self rowsOf: anEnablement) at: 'Startup handler')
				includesSubstring: 'does nothing while the workbench is not enabled').
	anEnablement enableAtNextStart.
	theRows := self rowsOf: anEnablement.
	self assert: (theRows at: 'Setting') equals: anEnablement stateText.
	self assert: (theRows at: 'Startup handler') equals: 'registered'.
	self
		assert: ((theRows at: 'Workbench') includesSubstring: anEnablement notActivatedReason).
	self assert: (theRows at: 'Start card') equals: 'not offered'.
	[ anEnablement enable.
	theRows := self rowsOf: anEnablement.
	self assert: (theRows at: 'Setting') equals: 'enabled'.
	self assert: (theRows at: 'Workbench') equals: 'active at /workbench'.
	self assert: (theRows at: 'Start card') equals: 'offered to the Start section'.
	aView := GtLWorkbenchActivation
			useEnablement: anEnablement
			during: [ GtLWorkbenchActivation gtEnablementFor: GtPhlowEmptyView new ].
	self assert: aView title asString equals: 'Enablement'.
	aScripter := BlScripter new
			extent: 900 @ 400;
			element: (aView asElementDo: [ :anElement | anElement ]);
			yourself.
	aScripter pulseUntilReady.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	anEnablement disable.
	theRows := self rowsOf: anEnablement.
	self
		assert: (theRows at: 'Workbench')
		equals: 'not active, at /workbench: ' , anEnablement disabledReason ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> enablementWithDefault: aWorkbench [
	^ (GtLWorkbenchEnablement
		activation: nil
		sessionManager: SessionManager new
		homes: #())
		defaultWorkbench: aWorkbench;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> enablingActivatesAndDisablingDeactivates [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 enable registers the startup handler and activates the workbench: the lease, the scan, the monitor and the workbench MCP tools service of the settings. disable applies the quit policy, so the work sessions keep running, stops the workbench MCP tools service but keeps its port, stops the monitor, releases the lease and unregisters the handler. Enabling again serves the workbench MCP tools again'>
	| aWorkSession aWorkbench aServer anEnablement theLeft |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aServer := GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService server: aServer.
	aWorkbench settings at: #workbenchMcpToolsPort put: 8399.
	anEnablement := self enablementOf: aWorkbench homes: #().
	[ self assert: anEnablement enable == aWorkbench.
	self assert: aWorkbench saveSettings isNil.
	self assert: anEnablement isEnabled.
	self
		assert: (anEnablement sessionManager hasRegistered: GtLWorkbenchActivation name).
	self assert: aWorkbench monitor isRunning.
	self assert: aWorkbench lease state equals: #held.
	self
		assert: (aWorkbench workSessions collect: [ :each | each name ]) asArray
		equals: {aWorkSession name}.
	self assert: aServer isRunning.
	theLeft := anEnablement disable.
	self assert: theLeft isEmpty.
	self assert: anEnablement isEnabled not.
	self
		assert: (anEnablement sessionManager hasRegistered: GtLWorkbenchActivation name) not.
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench layout leaseFile exists not.
	self assert: aServer isRunning not.
	self assert: aWorkbench settings workbenchMcpToolsPort equals: 8399.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) size
		equals: 1.
	self assert: anEnablement enable == aWorkbench.
	self assert: aWorkbench lease state equals: #held.
	self assert: aServer isRunning ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ anEnablement
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> entriesOf: anEnablement [
	^ (anEnablement activation workbench layout root fileSystem root allChildren
		collect: [ :each | each fullName ]) asArray
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> newSessionAndContinueSayThatTheWorkbenchIsDisabled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 while the workbench is disabled, the New session and Continue a conversation actions of an open Workbench tool are disabled, and their previews say that the workbench is disabled and how to enable it, as the tool''s note does'>
	| aWorkbench anEnablement theActions |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	[ anEnablement enable.
	anEnablement disable.
	theActions := {aWorkbench gtNewSessionActionFor: GtPhlowAction noAction.
			aWorkbench gtContinueConversationActionFor: GtPhlowAction noAction} ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	self
		assert: (theActions
				collect: [ :each | each menuDisableIfPresent: [ :aBlock | aBlock value ] ifAbsent: [ false ] ])
		equals: #(true true).
	self
		assert: (theActions collect: [ :each | GtLWorkbenchActionsExamples new previewOf: each ])
		equals: (Array new: 2 withAll: aWorkbench readOnlyReason).
	self
		assert: aWorkbench readOnlyReason
		equals: 'the workbench is disabled in this image: GtLWorkbenchActivation enable enables it'.
	^ theActions
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> noteOfCard: aCard [
	^ (aCard query // #'home-card-note') anyOne text asString
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> openToolsShowTheDeactivation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the Workbench tool, a work session tool and a Work sessions card that are open when the workbench is disabled say why it refuses to act, and disable New session; enabling again clears it'>
	| aWorkSession aWorkbench anEnablement aTool aSessionTool aCard aScripter |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOf: aWorkbench homes: #().
	[ anEnablement enable.
	aTool := (GtLWorkbenchToolElement new workbench: aWorkbench) vExact: 400.
	aSessionTool := (GtLWorkSessionToolElement new workSession: aWorkSession)
			vExact: 300.
	aCard := (GtLStartCardElement newInHomeFor: aWorkbench) vExact: 300.
	aScripter := BlScripter new
			extent: 1200 @ 1100;
			element: (BrVerticalPane new
					matchParent;
					addChildren: {aTool.
							aSessionTool.
							aCard});
			yourself.
	aScripter pulseUntilReady.
	self assert: aTool noteText isEmpty.
	self assert: (self noteOfCard: aCard) isEmpty.
	anEnablement disable.
	aScripter pulseUntilReady.
	self assert: aTool noteText equals: anEnablement disabledReason.
	self
		assert: aSessionTool header stateReasonText
		equals: anEnablement disabledReason.
	self assert: (self noteOfCard: aCard) equals: anEnablement disabledReason.
	self assert: (aCard query // #newSession) anyOne isEnabled not.
	self assert: (aTool query // #newSession) anyOne isEnabled not.
	anEnablement enable.
	aScripter pulseUntilReady.
	self assert: aTool noteText isEmpty.
	self
		assert: aSessionTool header stateReasonText
		equals: aWorkSession statusBadge reason asString.
	self assert: (aCard query // #newSession) anyOne isEnabled.
	self assert: (aTool query // #newSession) anyOne isEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ aScripter
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> rowsOf: anEnablement [
	^ (anEnablement overviewRows collect: [ :each | each key -> each value ])
		asDictionary
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> startCardAppearsAndDisappearsInTheStartSection [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the utility refreshes the homes without a restart: GT''s Start section has no workbench card while the workbench is not enabled; enable shows the card on the activated workbench, and disable hides it again'>
	| aWorkbench theHomes aSection anEnablement aScripter |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theHomes := OrderedCollection new.
	anEnablement := self enablementOf: aWorkbench homes: theHomes.
	^ GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ [ aSection := GtLExampleStartSection new.
			theHomes add: aSection.
			aScripter := BlScripter new
					extent: 1600 @ 600;
					model: anEnablement;
					element: aSection;
					yourself.
			aScripter pulseUntilReady.
			self
				assert: ((aScripter element query // BrLabel) all
						anySatisfy: [ :each | each text asString = 'Start' ]).
			self assert: (self workbenchCardsIn: aScripter) isEmpty.
			anEnablement enable.
			aScripter pulseUntilReady.
			self assert: (self workbenchCardsIn: aScripter) size equals: 1.
			self assert: (self workbenchCardsIn: aScripter) first workbench == aWorkbench.
			anEnablement disable.
			aScripter pulseUntilReady.
			self assert: (self workbenchCardsIn: aScripter) isEmpty.
			GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
			aScripter ]
				ensure: [ aWorkbench monitor stop.
					aWorkbench lease release ] ]
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> startCardElementIn: anElement [
	^ anElement withAllChildrenBreadthFirst
		detect: [ :each | each class == GtLStartCardElement ]
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> startupHandlerDoesNothingWhileDisabled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 nothing happens at image start or quit while the workbench is not enabled, even where the handler is registered: no reset, no activation, no announcement, no file, no process, no lease'>
	| anEnablement theEntries theAnnouncements anAnnouncer aLastError |
	anEnablement := self disabledWorkbench.
	anEnablement sessionManager registerUserClassNamed: GtLWorkbenchActivation name.
	theEntries := self entriesOf: anEnablement.
	theAnnouncements := OrderedCollection new.
	anAnnouncer := GtLWorkbenchActivation announcer.
	anAnnouncer
		when: GtLWorkbenchActivated
		do: [ :each | theAnnouncements add: each ]
		for: self.
	aLastError := GtLWorkbenchActivation lastError.
	[ GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ GtLWorkbenchActivation startUp: true.
			GtLWorkbenchActivation shutDown: true ] ]
		ensure: [ anAnnouncer unsubscribe: self.
			anEnablement activation workbench monitor stop ].
	self assert: theAnnouncements isEmpty.
	self assert: GtLWorkbenchActivation lastError equals: aLastError.
	self assertNothingChangedFor: anEnablement since: theEntries.
	^ anEnablement
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> theCardActivatesWithTheEnablementItWasMadeWith [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the Start card decides and activates with one enablement: a card made while an example''s enablement is in place activates that enablement''s workbench when it is shown later, outside it, as GtHome shows its cards from another process'>
	| anEnablement aWorkbench aCard anElement |
	anEnablement := self enabledWorkbenchNotYetActive.
	aWorkbench := anEnablement activation workbench.
	aCard := GtLWorkbenchActivation
			useEnablement: anEnablement
			during: [ GtHomeMultiCardGetStartedSection new gtLWorkbenchCard ].
	[ anElement := aCard asElement.
	self assert: (self startCardElementIn: anElement) workbench == aWorkbench.
	self assert: aWorkbench monitor isRunning ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ].
	^ anElement
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> theExampleEnablementIsTheExampleProcessOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 an example puts its enablement in place of the image''s for its own process only: another process, such as the UI of the user''s worlds or the workbench MCP tools service, keeps the image''s enablement while the example runs'>
	| theImages anEnablement aSemaphore theSeen |
	theImages := GtLWorkbenchActivation enablement.
	anEnablement := self disabledWorkbench.
	aSemaphore := Semaphore new.
	theSeen := OrderedCollection new.
	GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ self assert: GtLWorkbenchActivation enablement == anEnablement.
			[ [ theSeen add: GtLWorkbenchActivation enablement ]
				on: Error
				do: [ :anError | theSeen add: anError ].
			aSemaphore signal ]
				forkAt: Processor activePriority
				named: 'GtL enablement probe'.
			aSemaphore waitTimeoutSeconds: 5 ].
	self assert: theSeen size equals: 1.
	self assert: theSeen first == theImages.
	self assert: GtLWorkbenchActivation enablement == theImages.
	^ anEnablement
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> theImageStartActivatesAndShowsTheCard [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 the next image start of an enabled workbench activates it, announces it and rebuilds the homes, so a Start section built before shows the card'>
	| theHomes anEnablement aWorkbench aSection aScripter theActivated |
	theHomes := OrderedCollection new.
	anEnablement := self
			enablementOf: GtLWorkbenchExamples new memoryWorkbench
			homes: theHomes.
	aWorkbench := anEnablement activation workbench.
	anEnablement enableAtNextStart.
	theActivated := OrderedCollection new.
	anEnablement announcer
		when: GtLWorkbenchActivated
		do: [ :each | theActivated add: each workbench ]
		for: self.
	GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ [ aSection := GtLExampleStartSection new.
			theHomes add: aSection.
			aScripter := BlScripter new
					extent: 1600 @ 600;
					element: aSection;
					yourself.
			aScripter pulseUntilReady.
			self assert: (self workbenchCardsIn: aScripter) isEmpty.
			anEnablement activateAtImageStart.
			aScripter pulseUntilReady.
			self assert: (self workbenchCardsIn: aScripter) size equals: 1.
			self assert: (self workbenchCardsIn: aScripter) first workbench == aWorkbench.
			self assert: aWorkbench monitor isRunning.
			self assert: anEnablement offersTheWorkbench.
			self assert: theActivated asArray equals: {aWorkbench} ]
				ensure: [ anEnablement announcer unsubscribe: self.
					aWorkbench monitor stop.
					aWorkbench lease release ] ].
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchEnablementExamples >> theToggleOpensWhyEnablingFailed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 when enabling from the Coder toggle fails (here its lease file cannot be taken), the UI process is not interrupted: the toggle can be clicked again and opens the error, which the monitor''s errors note too'>
	| anEnablement aWorkbench aToggle aScripter theSpawned |
	anEnablement := self disabledWorkbench.
	aWorkbench := anEnablement activation workbench.
	aWorkbench layout leaseFile ensureCreateDirectory / 'in-the-way'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'in the way' ].
	theSpawned := OrderedCollection new.
	GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ [ aToggle := (GtLWorkbenchActivation
					gtEnabledToggleFor: GtPhlowAction noAction)
					asElement: [ :anElement | anElement ]
					withHostElement: BlElement new.
			aToggle
				when: GtPhlowObjectToSpawn
				do: [ :anEvent | theSpawned add: anEvent object ].
			aScripter := BlScripter new
					element: aToggle;
					yourself.
			aScripter pulseUntilReady.
			aScripter
				clickStep: [ :aStep | 
					aStep
						label: 'Turn the workbench on';
						onSelf ].
			aScripter pulseUntilReady ]
				ensure: [ aWorkbench monitor stop.
					aWorkbench lease release ] ].
	self assert: aToggle isEnabled.
	self assert: theSpawned size equals: 1.
	self assert: (theSpawned first messageText includesSubstring: 'lease.lock').
	self
		assert: (aWorkbench monitor errors first value
				beginsWith: 'enabling failed: ' , theSpawned first class name).
	^ theSpawned first
]

{ #category : 'support' }
GtLWorkbenchEnablementExamples >> workbenchCardsIn: aScripter [
	^ (aScripter element query // GtLStartCardElement) all
]
