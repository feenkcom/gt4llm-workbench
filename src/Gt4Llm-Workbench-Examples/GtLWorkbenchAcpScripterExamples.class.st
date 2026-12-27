"
I test the work session tool of a Claude through ACP session, with BlScripter driving the real UI on a fake workbench.

Through ACP the agent runs in the agent image, over the Agent Client Protocol; here {{gtClass:GtLFakeAcpImage}} plays that image.

My work sessions come from {{gtMethod:GtLWorkbenchAcpExamples>>#acpWaitingForYou}}: an ACP agent that ended its turn and waits for the user. I cover:
- the agent's properties in the header ({{gtClass:GtLAgentSessionPropertiesExpander}}): building the header asks the agent image nothing, and shows the settings the run started with, then the live options the image reports ({{gtMethod:GtLWorkbenchAcpScripterExamples>>#headerChangesTheLiveAcpSessionSettings}})
- a change in the header goes to the running session and is kept for the next conversation
- a reading that fails or answers nothing yet is asked again only after a while, and an image that cannot report its live settings shows those of the next run and says why
- the context used, exactly as the ACP session reports it ({{gtMethod:GtLWorkbenchAcpScripterExamples>>#headerShowsTheExactContextUsedOfAnAcpRun}})
- the Chat composer, whose prompt goes to the live ACP session within the same run ({{gtMethod:GtLWorkbenchAcpScripterExamples>>#chatComposerContinuesTheAcpConversationWhileTheAgentRuns}})
- the agent choice of the New session form, filled by the profile, editable, and deciding the steps Create runs ({{gtMethod:GtLWorkbenchAcpScripterExamples>>#requestFormAgentChoiceIsFilledByTheProfileAndEditable}})

My helpers to host the tool, find its header and its form are those of {{gtClass:GtLWorkbenchScripterExamples}}.

{{gtExample:GtLWorkbenchAcpScripterExamples>>#headerChangesTheLiveAcpSessionSettings|codeExpanded=false|previewExpanded=true|previewHeight=400}}
"
Class {
	#name : 'GtLWorkbenchAcpScripterExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> acpHeaderAsksAStartingSessionAgainOnlyAfterAWhile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 while the agent image has no live settings to report yet (the ACP session starts), the header asks it again at most every few seconds, and an answer that is still empty keeps the expanded properties as they are'>
	| anAcp aWorkSession aLaunch aScripter anExpander theRows |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	aLaunch := (anAcp acpImageOf: aWorkSession workbench)
			launchAt: aWorkSession currentRun launchId.
	aLaunch at: 'state' put: 'starting'.
	aScripter := self scripters toolOn: aWorkSession.
	anExpander := (self scripters headerIn: aScripter) agentProperties.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	theRows := (anExpander query // #'header-agent-rows') anyOne.
	self
		assert: (anAcp evaluationsOf: aWorkSession including: 'configOptionsOf:') size
		equals: 1.
	5
		timesRepeat: [ aWorkSession announceAspect: #status.
			aScripter pulseUntilReady ].
	self
		assert: (anAcp evaluationsOf: aWorkSession including: 'configOptionsOf:') size
		equals: 1.
	aWorkSession environment clock advance: 5 seconds.
	aWorkSession announceAspect: #status.
	aScripter pulseUntilReady.
	self
		assert: (anAcp evaluationsOf: aWorkSession including: 'configOptionsOf:') size
		equals: 2.
	self assert: anExpander sessionProperties hasLiveOptions not.
	self assert: (anExpander query // #'header-agent-rows') anyOne == theRows.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> acpHeaderBuildsWithoutAskingTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 building the header of an ACP session asks the agent image nothing: the properties come from the settings the run started with until the first reading, scheduled in the background, answers'>
	| anAcp aWorkSession aScheduler aScripter anExpander aRefresh |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	self
		assert: (aWorkSession
				changeClaudeSettings: (aWorkSession spec agentKind settings copy
						effort: 'max';
						yourself)) isNil.
	aScheduler := GtLSteppedScheduler new.
	aWorkSession environment scheduler: aScheduler.
	aScripter := self scripters toolOn: aWorkSession.
	anExpander := (self scripters headerIn: aScripter) agentProperties.
	self
		assert: (anAcp evaluationsOf: aWorkSession including: 'configOptionsOf:') isEmpty.
	self assert: anExpander sessionProperties hasLiveOptions not.
	self
		assert: (anExpander query // #'header-agent-effort') anyOne text asString
		equals: 'default'.
	aRefresh := anExpander sessionProperties lastRefresh.
	self assert: aRefresh isPending.
	self assert: (aScheduler pending includes: aRefresh).
	aScheduler runNext.
	aScripter pulseUntilReady.
	self
		assert: (anAcp evaluationsOf: aWorkSession including: 'configOptionsOf:') size
		equals: 1.
	self assert: anExpander sessionProperties hasLiveOptions.
	self
		assert: (anExpander query // #'header-agent-effort') anyOne text asString
		equals: 'medium'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> acpHeaderReadsAgainAfterAFailedReading [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 a reading of the live settings that fails (the channel timed out) keeps the header of a running ACP session live: it says why, reads again at a later update, and a change then goes to the running session'>
	| anAcp aWorkSession anAcpImage aCount aScripter anExpander |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	anAcpImage := anAcp acpImageOf: aWorkSession workbench.
	aCount := 0.
	aWorkSession environment host processes
		answer: [ :aSource | 
			aCount := aCount + 1.
			aCount = 1 ifTrue: [ self error: 'timed out' ].
			anAcpImage configOptionsTextFor: aSource ]
		toEvaluationsIncluding: 'current configOptionsOf:'.
	aScripter := self scripters toolOn: aWorkSession.
	anExpander := (self scripters headerIn: aScripter) agentProperties.
	self assert: aCount equals: 1.
	self assert: anExpander sessionProperties isLive.
	self assert: anExpander sessionProperties hasLiveOptions not.
	self
		assert: (anExpander sessionProperties note
				includesSubstring: 'could not read its settings (timed out)').
	self
		assert: (anExpander query // #'header-agent-tag') anyOne text asString
		equals: 'live'.
	aWorkSession environment clock advance: 5 seconds.
	aWorkSession announceAspect: #status.
	aScripter pulseUntilReady.
	self assert: aCount equals: 2.
	self assert: anExpander sessionProperties hasLiveOptions.
	anExpander sessionProperties setConfigOption: 'effort' value: 'high'.
	aScripter pulseUntilReady.
	self assert: anAcpImage configChanges asArray equals: {'effort' -> 'high'}.
	self assert: aWorkSession spec agentKind settings effort equals: 'high'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> acpHeaderReadsTheLiveSettingsOnceTheSessionIsReady [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 a header opened while the ACP session starts (right after Create) shows the settings the run starts with, not "not offered", and reads the live options again at a later change of the work session once the agent image has the session'>
	| anAcp aWorkSession aLaunch aScripter anExpander |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	aLaunch := (anAcp acpImageOf: aWorkSession workbench)
			launchAt: aWorkSession currentRun launchId.
	aLaunch at: 'state' put: 'starting'.
	aScripter := self scripters toolOn: aWorkSession.
	anExpander := (self scripters headerIn: aScripter) agentProperties.
	self assert: anExpander sessionProperties hasLiveOptions not.
	self
		assert: (anExpander query // #'header-agent-effort') anyOne text asString
		equals: 'default'.
	aLaunch at: 'state' put: 'ready'.
	aWorkSession environment clock advance: 5 seconds.
	aWorkSession announceAspect: #status.
	aScripter pulseUntilReady.
	self assert: anExpander sessionProperties hasLiveOptions.
	self
		assert: (anExpander query // #'header-agent-effort') anyOne text asString
		equals: 'medium'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchAcpScripterExamples >> agentToggle: anId in: aScripter [
	^ (aScripter element query // anId) anyOne
]

{ #category : 'fixtures' }
GtLWorkbenchAcpScripterExamples >> assertNoRenderingErrorsIn: aScripter [
	self scripters assertNoRenderingErrorsIn: aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> chatComposerContinuesTheAcpConversationWhileTheAgentRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.9 the Chat composer of the work session tool sends a prompt to the ACP agent while it runs and waits for you: the live ACP session in the agent image takes it; the run and its adapter stay'>
	| anAcp aWorkSession aFirstRun aScripter aComposer theStarts |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	aFirstRun := aWorkSession currentRun.
	aWorkSession workbench monitor probeAll.
	aScripter := self scripters
			scripterOn: aWorkSession gtDefaultInspectorTool
			model: aWorkSession.
	aComposer := (aScripter element query // GtLAgentComposerElement) anyOne.
	self assert: aComposer sendChoice id equals: #resumeAgent.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Focus the chat input';
				id: #'chat-input' ].
	aScripter
		typeStep: [ :aStep | 
			aStep
				label: 'Type the prompt';
				text: 'Now run the tests' ].
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Continue the conversation';
				id: #'chat-send' ].
	aScripter pulseUntilReady.
	self assert: aWorkSession currentRun == aFirstRun.
	self assert: aFirstRun hasEnded not.
	self assert: aWorkSession conversations size equals: 1.
	self assert: (anAcp acpImageOf: aWorkSession workbench) prompts size equals: 1.
	self
		assert: ((anAcp acpImageOf: aWorkSession workbench) prompts first
				includesSubstring: 'Now run the tests').
	theStarts := anAcp evaluationsOf: aWorkSession including: 'startFromSton:'.
	self assert: theStarts size equals: 1.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> headerChangesTheLiveAcpSessionSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 the properties expander of a running ACP session shows its live configuration options, read from the agent image; a change is sent to the running session and kept in the work session''s settings for the next conversation'>
	| anAcp aWorkSession anAcpImage aScripter anExpander |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	anAcpImage := anAcp acpImageOf: aWorkSession workbench.
	aScripter := self scripters toolOn: aWorkSession.
	anExpander := (self scripters headerIn: aScripter) agentProperties.
	self assert: anExpander sessionProperties isLive.
	self assert: anExpander sessionProperties hasLiveOptions.
	self
		assert: (anExpander query // #'header-agent-tag') anyOne text asString
		equals: 'live'.
	self
		assert: (anExpander query // #'header-agent-effort') anyOne text asString
		equals: 'medium'.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	self
		assert: ((anExpander query // #'header-agent-note') anyOne text asString
				includesSubstring: 'a change goes to the running session').
	self scripters accept: 'high' for: 'effort' in: anExpander.
	aScripter pulseUntilReady.
	self assert: anAcpImage configChanges asArray equals: {'effort' -> 'high'}.
	self assert: anExpander sessionProperties failureText isNil.
	self assert: aWorkSession spec agentKind settings effort equals: 'high'.
	self
		assert: aWorkSession descriptorOnDisk spec agentKind settings effort
		equals: 'high'.
	anExpander collapse.
	aScripter pulseUntilReady.
	self
		assert: (anExpander query // #'header-agent-effort') anyOne text asString
		equals: 'high'.
	anExpander sessionProperties setConfigOption: 'fast' value: 'on'.
	self
		assert: anExpander sessionProperties failureText
		equals: 'the adapter does not offer fast'.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> headerShowsTheExactContextUsedOfAnAcpRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.4 the header shows the context the ACP session reports in percent, exactly, with the tokens in its tooltip; a click opens the context usage'>
	| anAcp aWorkSession aScripter aHeader |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	(anAcp acpImageOf: aWorkSession workbench) useContext: 46000 of: 200000.
	aWorkSession workbench monitor probeAll.
	aScripter := self scripters toolOn: aWorkSession.
	aHeader := self scripters headerIn: aScripter.
	self assert: aHeader contextLabel visibility isVisible.
	self assert: aHeader contextLabel text asString equals: '23%'.
	self
		assert: aHeader contextTooltipText
		equals: 'Context used: 46000 of 200000 tokens, reported by the ACP session'.
	self
		assert: aHeader contextLabel boundsInSpace left
				>= (aHeader query // #'header-state-reason') anyOne boundsInSpace right.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Open the context used';
				id: #'header-context-used' ].
	aScripter pulseUntilReady.
	self assert: aScripter element pages size equals: 2.
	self
		assert: (aScripter element pages last contentElement query // GtInspector) anyOne
				objectHolder object isEstimate not.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> olderAcpImageShowsTheNextRunSettings [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-6.7 an agent image whose agent-image package cannot report the live settings shows the settings of the next run in the header, and says why'>
	| anAcp aWorkSession aScripter anExpander |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkSession := anAcp acpWaitingForYou.
	(anAcp acpImageOf: aWorkSession workbench) beOlderDriver.
	aScripter := self scripters toolOn: aWorkSession.
	anExpander := (self scripters headerIn: aScripter) agentProperties.
	self assert: anExpander sessionProperties isLive not.
	self
		assert: (anExpander query // #'header-agent-tag') anyOne text asString
		equals: 'next run'.
	self
		assert: (anExpander sessionProperties note
				includesSubstring: 'this agent image cannot report its live settings').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Expand the agent properties';
				id: #'header-agent-properties' ].
	self
		assert: ((anExpander query // #'header-agent-note') anyOne text asString
				includesSubstring: 'cannot report its live settings').
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchAcpScripterExamples >> requestFormAgentChoiceIsFilledByTheProfileAndEditable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-3.8 agent-workbench/request-1.7 the agent (Claude in Terminal / Claude through ACP / No agent) is an editable setting the profile fills; Create runs the steps of the chosen launch mode'>
	| aWorkbench aScripter aForm |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench addProfile: GtLWorkbenchAcpExamples new acpProfile.
	aScripter := self scripters
			tallScripterOn: (GtInspectorTool forObject: aWorkbench newRequest)
			model: aWorkbench.
	aForm := self scripters formIn: aScripter.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Choose the ACP profile';
				id: (self scripters
						idOfProfileNamed: 'Fake installation + Claude through ACP'
						in: aWorkbench) ].
	self assert: aForm request runModeChoice equals: #acp.
	self assert: (self agentToggle: #'run-mode-acp' in: aScripter) isActivated.
	self
		assert: ((self scripters previewTextsOf: aForm) includes: 'Provision the ACP adapter').
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Choose Claude in Terminal';
				id: #'run-mode-terminal' ].
	self assert: aForm request runModeChoice equals: #terminal.
	self assert: (self agentToggle: #'run-mode-terminal' in: aScripter) isActivated.
	self assert: (self agentToggle: #'run-mode-acp' in: aScripter) isActivated not.
	self
		assert: ((self scripters previewTextsOf: aForm) includes: 'Trust agent folder').
	self
		assert: ((self scripters previewTextsOf: aForm) includes: 'Provision the ACP adapter')
				not.
	self assert: aForm request draftSpec configurationParts size equals: 1.
	aScripter
		clickStep: [ :aStep | 
			aStep
				label: 'Choose Claude through ACP again';
				id: #'run-mode-acp' ].
	self assert: aForm request runModeChoice equals: #acp.
	self assert: aForm request spec launchMode formChoice equals: #acp.
	self assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLWorkbenchAcpScripterExamples >> scripters [
	^ GtLWorkbenchScripterExamples new
]
