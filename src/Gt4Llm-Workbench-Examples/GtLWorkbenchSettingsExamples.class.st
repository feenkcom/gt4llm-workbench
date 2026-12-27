"
I test the settings of a workbench as one list of setting objects ({{gtMethod:GtLWorkbenchSettings class>>#all}}).

Persistence, the known keys and the Settings view all read that list.

The examples cover:
- every setting has its type, label, description, default and key in `settings.json` ({{gtMethod:GtLWorkbenchSettingsExamples>>#everySettingSaysWhatItChangesAndItsDefault}})
- a long setting says what it changes in two sentences and links its reference page
- every setting reads back what it writes to `settings.json`, and the keys this workbench does not know are kept ({{gtMethod:GtLWorkbenchSettingsExamples>>#everySettingRoundTripsThroughSettingsJson}})
- a value of `settings.json` its type refuses, such as a port range that does not parse or a text for a number, takes the default, and the Settings view says why ({{gtMethod:GtLWorkbenchSettingsExamples>>#valuesOfAnotherTypeTakeTheDefaultAndSayWhy}})
- the heartbeat period reaches the image through the startup script, and the end hook timeout reaches a work session's operations
- a workbench image that does not hold the lease refuses a setting change with the reason

{{gtExample:GtLWorkbenchSettingsExamples>>#valuesOfAnotherTypeTakeTheDefaultAndSayWhy|codeExpanded=false|previewExpanded=true|previewHeight=300}}
"
Class {
	#name : 'GtLWorkbenchSettingsExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> claudeFolderSaysItInTwoSentencesAndLinksItsPage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.8 a long setting says what it changes in two sentences, and its cell in the Settings view links the reference page that tells the rest'>
	| aSetting aCell aLink |
	aSetting := GtLWorkbenchSettings all
			detect: [ :each | each key = #claudeFolder ].
	self assert: (aSetting description allRangesOfSubstring: '. ') size equals: 1.
	self assert: (aSetting description endsWith: '.').
	self
		assert: aSetting referencePageTitle
		equals: 'Agent Workbench: agents (reference)'.
	self
		assert: (aSetting descriptionText
				endsWith: 'See the page Agent Workbench: agents (reference)').
	aCell := GtLSettingEditorElement labelCellFor: aSetting.
	aLink := (aCell query // #'reference-claudeFolder') anyOne.
	self
		assert: aLink text asString
		equals: 'See the page Agent Workbench: agents (reference)'.
	self
		assert: (aCell query // #'description-claudeFolder') anyOne text asString
		equals: aSetting description.
	self
		assert: ((GtLSettingEditorElement
				labelCellFor: (GtLWorkbenchSettings all detect: [ :each | each key = #mcpPortRange ]))
				query // #'reference-mcpPortRange') all isEmpty.
	^ aCell
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> everySettingRoundTripsThroughSettingsJson [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 agent-workbench/request-7.7 agent-workbench/request-9.12 agent-workbench/request-9.17 agent-workbench/request-10.15 agent-workbench/request-12.5 agent-workbench/request-14.4 every setting is one object of one list, with its type, label and key in settings.json; a value typed for each one survives the write and the read, and the keys are the ones settings.json always had, with the Bedrock settings of and the three port ranges of, ''s first release with the workbench, and ''s skill pages of the workbench agent; the types each agent offers (Claude settings types for Claude Code, sign-in types for Codex) are a setting of settings.json (claudeSignInTypes, codexSignInTypes), and so are whether new Codex runs in Terminal write the workbench''s hooks (codexWritesHooks) and skip their review (codexBypassesHookTrust), and the Claude folder new requests start from (claudeFolder), and how long the end of an operation waits for the monitor''s next probe (endHookTimeoutSeconds)'>
	| theSettings aSettings theTexts aReadBack |
	theSettings := GtLWorkbenchSettings all.
	self
		assert: (theSettings collect: [ :each | each jsonKey ]) asSet
		equals: #('mcpPortRange' 'controlPortRange' 'otherPortRange' 'imageStartTimeoutSeconds' 'agentLaunchTimeoutSeconds' 'adapterInstallTimeoutSeconds' 'channelTimeoutSeconds' 'monitorPeriodSeconds' 'transcriptPeriodSeconds' 'maxRunningImages' 'stopWorkSessionsOnQuit' 'stopAllAtNextQuit' 'stopTimeoutSeconds' 'terminateTimeoutSeconds' 'endHookTimeoutSeconds' 'stopAllTimeoutSeconds' 'saveTimeoutSeconds' 'probeTimeoutSeconds' 'unresponsiveAfterSeconds' 'heartbeatPeriodSeconds' 'transcriptChunksPerTick' 'backgroundPriority' 'workbenchToolsPort' 'workbenchAgentFolder' 'agentHome' 'claudeFolder' 'bedrockAwsProfile' 'bedrockAwsRegion' 'bedrockModelIds' 'bedrockAuthRefreshCommand' 'firstReleaseWithWorkbench' 'workbenchAgentSkillPages' 'claudeSignInTypes' 'codexSignInTypes' 'codexWritesHooks' 'codexBypassesHookTrust' 'writesBeaconLogs')
				asSet.
	self assert: GtLWorkbenchSettings knownKeys size equals: theSettings size.
	aSettings := GtLWorkbenchSettings new.
	theTexts := Dictionary new.
	theSettings
		do: [ :each | 
			| aText |
			aText := self typedTextFor: each.
			self assert: (each set: aText in: aSettings) isNil.
			theTexts at: each key put: aText ].
	aReadBack := GtLWorkbenchSettings
			fromDictionary: (NeoJSONReader fromString: (NeoJSONWriter toString: aSettings asDictionary)).
	theSettings
		do: [ :each | self assert: (each valueTextIn: aReadBack) equals: (theTexts at: each key) ].
	self
		assert: ((theSettings detect: [ :each | each key = #imageStartTimeout ])
				set: '0'
				in: aSettings)
		equals: 'Image start timeout (s): a duration is a positive number of seconds, such as 0.3 or 20'.
	^ theSettings
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> everySettingSaysWhatItChangesAndItsDefault [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 every setting has a description; its own view says what it changes, its default and its key in settings.json, and the workbench''s Settings view shows the description under the label, next to the value'>
	| theSettings aPort aView aCell |
	theSettings := GtLWorkbenchSettings all.
	self assert: (theSettings allSatisfy: [ :each | each description notEmpty ]).
	self
		assert: (theSettings collect: [ :each | each description ]) asSet size
		equals: theSettings size.
	aPort := theSettings detect: [ :each | each key = #mcpPortRange ].
	self
		assert: aPort descriptionText
		equals: aPort description , String cr , String cr , 'Default: 8300-8349' , String cr
				, 'Key in settings.json: mcpPortRange'.
	self
		assert: ((theSettings detect: [ :each | each key = #agentHome ]) descriptionText
				includesSubstring: 'Default: empty').
	self
		assert: (aPort gtDescriptionFor: GtPhlowEmptyView new) title asString
		equals: 'Description'.
	aView := GtLWorkbenchExamples new memoryWorkbench
			gtSettingsFor: GtPhlowEmptyView new.
	self
		assert: (aView columns collect: [ :each | each title asString ]) asArray
		equals: #('Setting' 'Value').
	aCell := GtLSettingEditorElement labelCellFor: aPort.
	self
		assert: (aCell query // #'description-mcpPortRange') anyOne text asString
		equals: aPort description.
	^ theSettings
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> heartbeatPeriodIsASettingTheStartupScriptPasses [
	"An image takes its heartbeat period from the workbench image's setting at its next start: settings.json keeps it, and the startup script, still one statement, passes it to the startup run."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 the heartbeat period as a setting'>
	| aWorkSession aScript aRead |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession workbench settings heartbeatPeriod: 3 seconds.
	aScript := (GtLStartupScript workSession: aWorkSession) write contents.
	self
		assert: (aScript includesSubstring: 'asFileReference heartbeatPeriod: 3 seconds ]').
	self assert: (RBParser parseExpression: aScript) isSequence not.
	aRead := GtLWorkbenchSettings new
			readFromDictionary: aWorkSession workbench settings asDictionary;
			yourself.
	self assert: aRead heartbeatPeriod equals: 3 seconds.
	self
		assert: GtLWorkbenchSettings new heartbeatPeriod
		equals: GtLStartupRun heartbeatPeriod.
	^ aScript
]

{ #category : 'examples - settings' }
GtLWorkbenchSettingsExamples >> readOnlyWorkbenchImageRefusesASettingChange [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 agent-workbench/rule-3 a settings change is gated by the lease: a workbench image without it refuses with the reason and settings.json keeps its value'>
	| aSecond aSetting aReason |
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOnTheSameRootIsReadOnly.
	aSetting := GtLWorkbenchSettings all
			detect: [ :each | each key = #maxRunningImages ].
	aReason := aSecond change: aSetting to: '99'.
	self assert: (aReason beginsWith: 'read-only').
	self assert: aSecond readSettings maxRunningImages ~= 99.
	^ aReason
]

{ #category : 'examples - activation' }
GtLWorkbenchSettingsExamples >> settingsReadBackWithUnknownKeys [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 settings persist in settings.json; readers keep unknown keys'>
	| aWorkbench aFile aReread |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFile := aWorkbench layout settingsFile.
	aFile ensureCreateFile.
	(GtLAtomicFile on: aFile)
		writeJson: (OrderedDictionary new
				at: 'maxRunningImages' put: 2;
				at: 'stopWorkSessionsOnQuit' put: true;
				at: 'monitorPeriodSeconds' put: 7;
				at: 'futureKey' put: 'kept';
				yourself).
	aReread := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	self assert: aReread settings maxRunningImages equals: 2.
	self assert: aReread settings stopWorkSessionsOnQuit.
	self assert: aReread settings monitorPeriod equals: 7 seconds.
	self assert: aReread settings imageStartTimeout equals: 120 seconds.
	aReread settings stopAllAtNextQuit: true.
	aReread saveSettings.
	self
		assert: ((GtLAtomicFile on: aFile) readJson at: 'futureKey')
		equals: 'kept'.
	self assert: ((GtLAtomicFile on: aFile) readJson at: 'stopAllAtNextQuit').
	^ aReread settings
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> theEndHookTimeoutOfAWorkSessionIsTheSetting [
	"How long the end of a work session's operation waits for the monitor's next probe is its target's endHookTimeout, which is the setting endHookTimeout: 60 s by default, since a monitor period can be longer than the core's 5 s."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 the end hook''s wait for the next probe is the setting endHookTimeout, 60 s by default'>
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession workbench settings endHookTimeout equals: 60 seconds.
	self assert: aWorkSession operationTarget endHookTimeout equals: 60 seconds.
	self
		assert: (aWorkSession workbench changeSettingAt: #endHookTimeout to: '2')
		equals: nil.
	self assert: aWorkSession operationTarget endHookTimeout equals: 2 seconds.
	^ aWorkSession operationTarget
]

{ #category : 'accessing' }
GtLWorkbenchSettingsExamples >> typedTextFor: aSetting [
	^ ({GtLDurationSettingType -> '0.3'.
		GtLIntegerSettingType -> '7'.
		GtLBooleanSettingType -> 'true'.
		GtLPortRangeSettingType -> '8640-8659'.
		GtLPathSettingType -> '/tmp/agent-home'.
		GtLHomePathSettingType -> '~/.claude-custom'.
		GtLTextSettingType -> 'gt-dev'.
		GtLModelIdsSettingType
			-> 'opus=eu.anthropic.claude-opus-5-5, haiku=eu.anthropic.claude-haiku-5-5'.
		GtLSetupTypesSettingType
			-> [ {GtLClaudeCodeAgentKind -> 'bedrock, none'.
					GtLCodexAgentKind -> 'codexHome, plain'} asDictionary
					at: aSetting type agentKindClass ].
		GtLPageTitlesSettingType
			-> ('Agent Workbench: controlling work sessions (skill)' , String lf
					, 'Workbench scripts')} asDictionary at: aSetting type class) value
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> unreadablePortRangesTakeTheDefaultAndSayWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a port range of settings.json that does not parse (a string, one port, reversed, outside 1024-65535) is not taken: the default is used, the Settings view says why, and the monitor probe and Create work'>
	| aRoot aWorkbench anElement aRefusal aCreate |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'mcpPortRange' put: '8300-8349';
					at: 'controlPortRange' put: #(9349 9300);
					at: 'otherPortRange' put: #(80 90);
					yourself).
	aRoot := aWorkbench layout root.
	self
		assert: aWorkbench settings portRangesByKind values asArray
		equals: #(#(8300 8349) #(9300 9349) #(9400 9449)).
	self
		assert: (aWorkbench settings refusedValueOf: #mcpPortRange)
		equals: 'settings.json has "8300-8349", not two ports from 1024 to 65535, low first, such as [8300, 8349]: the default 8300-8349 is used and written at the next save'.
	self assert: (aWorkbench settings refusedValueOf: #controlPortRange) notNil.
	self assert: (aWorkbench settings refusedValueOf: #otherPortRange) notNil.
	anElement := GtLSettingEditorElement
			setting: (GtLWorkbenchSettings all detect: [ :each | each key = #mcpPortRange ])
			workbench: aWorkbench.
	aRefusal := anElement childWithId: #'refusal-mcpPortRange'.
	self assert: aRefusal visibility equals: BlVisibility visible.
	self
		assert: aRefusal text asString
		equals: (aWorkbench settings refusedValueOf: #mcpPortRange).
	aWorkbench monitor probePortRange.
	self assert: aWorkbench monitor lastListeningPorts isEmpty.
	aWorkbench settings bedrockAwsRegion: 'eu-central-1'.
	aWorkbench
		lepiterDatabase: LeDatabase new;
		addProfile: GtLWorkbenchExamples new fakeProfile.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isDone description: [ aCreate summary ].
	^ aWorkbench settings
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> valuesOfAnotherTypeTakeTheDefaultAndSayWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a value of settings.json of another type than its setting (a text for true or false, a text or a number below 1 for a whole number, a number of seconds that is not above 0) is not taken: the default is used, the Settings view says why, and the lease, the request validation and Create work'>
	| aWorkbench aSettings aCreate |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'writesBeaconLogs' put: 'yes';
					at: 'maxRunningImages' put: 'three';
					at: 'transcriptChunksPerTick' put: -1;
					at: 'stopTimeoutSeconds' put: 0;
					at: 'probeTimeoutSeconds' put: 'soon';
					yourself).
	aSettings := aWorkbench settings.
	self
		assert: aSettings writesBeaconLogs
		equals: GtLWorkbenchSettings new writesBeaconLogs.
	self
		assert: aSettings maxRunningImages
		equals: GtLWorkbenchSettings new maxRunningImages.
	self
		assert: aSettings transcriptChunksPerTick
		equals: GtLWorkbenchSettings new transcriptChunksPerTick.
	self assert: aSettings stopTimeout equals: GtLWorkbenchSettings new stopTimeout.
	self
		assert: aSettings probeTimeout
		equals: GtLWorkbenchSettings new probeTimeout.
	self
		assert: ((aSettings refusedValueOf: #writesBeaconLogs)
				beginsWith: 'settings.json has "yes", not true or false: ').
	self
		assert: ((aSettings refusedValueOf: #maxRunningImages)
				beginsWith: 'settings.json has "three", not a whole number above 0: ').
	self
		assert: ((aSettings refusedValueOf: #transcriptChunksPerTick)
				beginsWith: 'settings.json has -1, not a whole number above 0: ').
	self
		assert: ((aSettings refusedValueOf: #stopTimeout)
				beginsWith: 'settings.json has 0, not a positive number of seconds: ').
	self
		assert: ((aSettings refusedValueOf: #probeTimeout)
				beginsWith: 'settings.json has "soon", not a positive number of seconds: ').
	self assert: aWorkbench lease acquire.
	aWorkbench settings bedrockAwsRegion: 'eu-central-1'.
	aWorkbench
		lepiterDatabase: LeDatabase new;
		addProfile: GtLWorkbenchExamples new fakeProfile.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkbench lease release.
	^ aSettings
]
