"
I test a work session request without its form: a profile and a request give a spec, and the preview is the plan Create runs.

The examples cover:
- every built-in profile describes what a work session made from it gets, and a Claude in Terminal profile starts its image with a GT window ({{gtMethod:GtLWorkbenchRequestExamples>>#everyBuiltInProfileShowsItsDescription}})
- the form's choices come from the registered image sources and launch modes, and choosing one sets that strategy ({{gtMethod:GtLWorkbenchRequestExamples>>#formChoicesComeFromTheRegisteredStrategies}})
- validation never probes a port: it reads the reservations and the ports the monitor saw, and Create probes a typed port in its first step, leaving no row when it fails there ({{gtMethod:GtLWorkbenchRequestExamples>>#requestValidationNeverProbesAPort}})
- a taken port is a problem once the monitor saw it listening, and a probe asked for while one is in flight runs again after it ({{gtMethod:GtLWorkbenchRequestExamples>>#requestWithTakenPort}})
- the preview equals the steps Create runs ({{gtMethod:GtLWorkbenchRequestExamples>>#previewEqualsCreateSteps}})

The request's edits, refusals and choices as a script uses them are in {{gtClass:GtLWorkbenchScriptingExamples}}.

{{gtExample:GtLWorkbenchRequestExamples>>#requestWithTakenPort|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchRequestExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchRequestExamples >> aProbeAskedForWhileOneIsInFlightRunsAfterIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a probe asked for while one of the same work session is in flight runs once more after it: the probe in flight may have read the work session before the change that asked for the new one, such as the end of an operation whose whenEnded: blocks wait for a probe that follows it'>
	| aWorkSession aScheduler theProbes |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScheduler := GtLDeferringScheduler new.
	aWorkSession environment scheduler: aScheduler.
	aWorkSession workbench monitor probeInBackground: aWorkSession.
	aWorkSession workbench monitor probeInBackground: aWorkSession.
	self assert: aScheduler pendingBlocks size equals: 1.
	aScheduler runPending.
	theProbes := aScheduler processNames
			select: [ :each | each beginsWith: 'GtL probe' ].
	self assert: theProbes size equals: 2.
	self assert: (aWorkSession workbench monitor isProbing: aWorkSession) not.
	^ theProbes
]

{ #category : 'examples - profiles' }
GtLWorkbenchRequestExamples >> claudeInTerminalProfilesStartImageWithWindow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.8 a work agent image of a Claude in Terminal profile has a GT window (--interactive, one marked world)'>
	| theSpecs |
	theSpecs := (GtLWorkbenchProfile builtIns
			select: [ :each | each name endsWith: 'Claude in Terminal' ])
			collect: [ :each | each template ].
	self assert: theSpecs size equals: 4.
	self assert: (theSpecs allSatisfy: [ :each | each vmMode = #interactive ]).
	self
		assert: (theSpecs allSatisfy: [ :each | each initialWorlds = #oneMarkedWorld ]).
	^ theSpecs
]

{ #category : 'examples' }
GtLWorkbenchRequestExamples >> everyBuiltInProfileShowsItsDescription [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/request-6.8 every built-in profile describes what a work session made from it gets, in its Description view, before its strategies; the Description of a profile with an agent names the agent kind with its Claude setup and settings'>
	| theProfiles |
	theProfiles := GtLWorkbenchProfile builtIns.
	self assert: theProfiles notEmpty.
	theProfiles
		do: [ :each | 
			| aView |
			self assert: each description notEmpty.
			self
				assert: (each descriptionText
						beginsWith: each name , String cr , String cr , each description).
			each template agentKind
				ifNotNil: [ :anAgentKind | 
					self
						assert: (each descriptionText
								endsWith: String cr , String cr , 'Agent: ' , anAgentKind summaryText) ].
			aView := each gtDescriptionFor: GtPhlowEmptyView new.
			self assert: aView title asString equals: 'Description'.
			self
				assert: aView priority < (each gtTemplateFor: GtPhlowEmptyView new) priority ].
	self
		assert: (GtLWorkbenchProfile releaseWithClaudeInTerminal descriptionText
				includesSubstring: 'Agent: Claude Code · the first Claude settings type the workbench offers · ').
	^ theProfiles
]

{ #category : 'examples' }
GtLWorkbenchRequestExamples >> formChoicesComeFromTheRegisteredStrategies [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 the image and agent choices of the New session form are the ones the image sources and launch modes declare, and choosing one sets that strategy'>
	| aRequest anElement theChoices |
	aRequest := GtLWorkbenchExamples new request.
	self
		assert: (GtLImageSource formChoices collect: [ :each | each key ]) asArray
		equals: #(#localBuild #release #copyOfInstallation #existingInstallation #profile).
	self
		assert: (GtLAgentLaunchMode formChoices collect: [ :each | each key ]) asArray
		equals: #(#terminal #acp #noAgent).
	#(#localBuild #release #copyOfInstallation #existingInstallation)
		do: [ :aChoice | 
			aRequest useImageChoice: aChoice text: ''.
			self assert: aRequest draftSpec imageSource formChoice equals: aChoice ].
	#(#acp #noAgent #terminal)
		do: [ :aChoice | 
			aRequest useRunModeChoice: aChoice.
			self assert: aRequest runModeChoice equals: aChoice ].
	anElement := GtLWorkSessionRequestElement new request: aRequest.
	anElement expandAllSections.
	theChoices := GtLImageSource formChoices.
	theChoices
		do: [ :each | 
			self
				assert: ((anElement query // each key) result
						collect: [ :aToggle | aToggle label asString ]) asArray
				equals: {each value} ].
	(GtLAgentLaunchMode formChoices reject: [ :each | each key = #noAgent ])
		do: [ :each | 
			self
				assert: ((anElement query // ('run-mode-' , each key) asSymbol) result
						collect: [ :aToggle | aToggle label asString ]) asArray
				equals: {each value} ].
	^ theChoices
]

{ #category : 'requests' }
GtLWorkbenchRequestExamples >> previewEqualsCreateSteps [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 agent-workbench/client-14.2 preview equals the steps create runs'>
	| aRequest thePreviewLabels anOperation |
	aRequest := GtLWorkbenchExamples new request.
	thePreviewLabels := aRequest preview steps collect: [ :each | each label ].
	anOperation := aRequest workbench create: aRequest.
	self
		assert: (anOperation steps collect: [ :each | each label ])
		equals: thePreviewLabels.
	self assert: thePreviewLabels first equals: 'Check the requested ports'.
	self assert: (thePreviewLabels at: 2) equals: 'Choose the session name'.
	self assert: (thePreviewLabels at: 3) equals: 'Create session folder'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRequestExamples >> requestValidationNeverProbesAPort [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 request validation reads the reservations and the monitor''s last listening ports; the explicit port is probed in the Create operation''s first step, and a create that failed there leaves no row'>
	| aRequest aWorkbench anOperation aSessions |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	aWorkbench environment host processes holdPortByForeignProcess: 8301.
	aRequest port: 8301 forService: 'mcp'.
	self assert: aRequest validate isEmpty.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Check the requested ports'.
	self
		assert: (anOperation reason
				includesSubstring: 'port 8301 for mcp is taken by another process').
	self assert: aWorkbench workSessions isEmpty.
	aSessions := aWorkbench layout sessionsDirectory.
	self assert: (aSessions exists not or: [ aSessions children isEmpty ]).
	aWorkbench monitor probeAllInBackground.
	self assert: (aWorkbench monitor lastListeningPorts includes: 8301).
	self assert: aRequest validate size equals: 1.
	^ anOperation
]

{ #category : 'requests' }
GtLWorkbenchRequestExamples >> requestWithTakenPort [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 explicit port conflict is a validation problem once the monitor saw the port listening (: validation never probes)'>
	| aRequest theProblems anOperation |
	aRequest := GtLWorkbenchExamples new request.
	aRequest workbench environment host processes holdPortByForeignProcess: 8301.
	aRequest workbench monitor probeAllInBackground.
	aRequest port: 8301 forService: 'mcp'.
	theProblems := aRequest validate.
	self assert: theProblems size equals: 1.
	self
		assert: theProblems first text
		equals: 'port 8301 for mcp is taken by another process'.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isRefused.
	self assert: aRequest workbench workSessions isEmpty.
	^ aRequest
]
