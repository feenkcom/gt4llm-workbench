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
- a setting the workbench sets itself changes only once settings.json is written; a write the file system refuses is answered, a value of the wrong kind is refused, Serve workbench MCP tools refuses a port outside 1-65535 while the running server keeps serving, and the quit policy still stops the work sessions ({{gtMethod:GtLWorkbenchSettingsExamples>>#aToolsPortItsSettingRefusesLeavesTheServerAsItWas}}, {{gtMethod:GtLWorkbenchSettingsExamples>>#aSettingsWriteTheFileSystemRefusesIsAnsweredAndTheQuitPolicyStillStops}})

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
GtLWorkbenchSettingsExamples >> aDefaultThatFollowsAnotherSettingKeepsFollowingItAfterASave [
	"The save timeout follows the image start timeout while it has no value of its own. A save writes it as null, not as the number it follows at that moment, so a later change of the image start timeout still moves it, also in the next workbench image that reads the file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 settings persist in settings.json; a default that follows another setting is written as no value, so that it keeps following it'>
	| aWorkbench aJson aReread |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	self assert: (aWorkbench changeSettingAt: #maxRunningImages to: '4') isNil.
	aJson := GtLCanonicalJson readFile: aWorkbench layout settingsFile.
	self assert: (aJson includesKey: 'saveTimeoutSeconds').
	self assert: (aJson at: 'saveTimeoutSeconds') isNil.
	self assert: (aWorkbench changeSettingAt: #imageStartTimeout to: '300') isNil.
	self assert: aWorkbench settings saveTimeout equals: 300 seconds.
	aWorkbench lease release.
	aReread := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	self assert: aReread settings saveTimeout equals: 300 seconds.
	self
		assert: (aReread settings
				at: #imageStartTimeout put: 200 seconds;
				saveTimeout)
		equals: 200 seconds.
	^ aReread settings
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aPathSettingIsAbsoluteByTheRuleOfTheHost [
	"What an absolute path is, is the rule of the host of this VM: on Windows a path setting takes C:\…, C:/… and \\server\share\… and refuses /…, on macOS the other way round. ~/… stays the agent home's on both."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 a setting refuses a value of the wrong type, with the reason'>
	| aWorkbench aProblemOf theWindowsPaths |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProblemOf := [ :aName :aValue | aWorkbench problemOfSettings: {aName -> aValue} asDictionary ].
	theWindowsPaths := #('C:\Users\someone\agents' 'C:/Users/someone/agents' '\\server\share\agents').
	GtLWorkbenchHostExamples new
		withHost: (GtLFakeHost on: GtLHost windows)
		do: [ theWindowsPaths
				do: [ :each | self assert: (aProblemOf value: #agentHome value: each) isNil ].
			self
				assert: (((aProblemOf value: #agentHome value: '/Users/someone/agents') ifNil: [ '' ])
						includesSubstring: 'not an absolute path').
			self assert: (aProblemOf value: #claudeFolder value: '~/.claude') isNil ].
	GtLWorkbenchHostExamples new
		withHost: (GtLFakeHost on: GtLHost macOS)
		do: [ self
				assert: (aProblemOf value: #agentHome value: '/Users/someone/agents') isNil.
			theWindowsPaths
				do: [ :each | self assert: (aProblemOf value: #agentHome value: each) notNil ].
			self assert: (aProblemOf value: #claudeFolder value: '~/.claude') isNil ].
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aPathSettingTakesOnlyAnAbsolutePath [
	"A path setting is an absolute path: a relative one would depend on the folder a process starts in. The folders an agent uses wherever it runs, such as the Claude folder, also take ~/… for the agent home."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 a setting refuses a value of the wrong type, with the reason'>
	| aWorkbench aProblemOf |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProblemOf := [ :aName :aValue | aWorkbench problemOfSettings: {aName -> aValue} asDictionary ].
	#(#agentHome #workbenchAgentFolder #claudeFolder)
		do: [ :aName | 
			self assert: (aProblemOf value: aName value: '/Users/someone/agents') isNil.
			self assert: (aProblemOf value: aName value: '') isNil.
			self
				assert: (((aProblemOf value: aName value: 'agents') ifNil: [ '' ]) asString
						includesSubstring: 'not an absolute path')
				description: [ aName ] ].
	self assert: (aProblemOf value: #claudeFolder value: '~/.claude') isNil.
	self assert: (aProblemOf value: #agentHome value: '~/agents') notNil.
	self
		assert: ([ (GtLWorkbenchSettings named: #agentHome ifNone: [ nil ]) type
				valueFrom: 'agents'.
			false ] on: Error do: [ :anError | anError return: true ]).
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aSaveForgetsTheValuesTheReadRefused [
	"A value of settings.json that its type refuses is noted, and the Settings view says why; any write of the file puts a value of that setting in it, so the next save, of another setting or by the workbench itself, forgets every refusal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.12 a value of settings.json of another type than its setting is not taken and the Settings view says why, until a save writes the default in its place'>
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'maxRunningImages' put: 'three';
					at: 'writesBeaconLogs' put: 'yes';
					yourself).
	self assert: aWorkbench lease acquire.
	self assert: (aWorkbench settingsFile refusedValueOf: #maxRunningImages) notNil.
	self
		assert: (aWorkbench
				useBedrockSettingsOf: (GtLBedrockClaudeSetup new
						awsRegion: 'eu-north-1';
						yourself)) isNil.
	self assert: aWorkbench settings bedrockAwsRegion equals: 'eu-north-1'.
	self assert: (aWorkbench settingsFile refusedValueOf: #maxRunningImages) isNil.
	self assert: (aWorkbench settingsFile refusedValueOf: #writesBeaconLogs) isNil.
	self
		assert: ((GtLCanonicalJson readFile: aWorkbench layout settingsFile)
				at: 'maxRunningImages')
		equals: GtLWorkbenchSettings new maxRunningImages.
	aWorkbench lease release.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aSettingsFileWithoutTheNewerKeysRefusesNothing [
	"A settings.json written before a setting existed has no key for it, as a file without preferredRunMode or memoryOfNewWorkSessions: the setting takes its default, and the Settings view shows no refusal."

	<gtExample>
	<return: #GtLWorkbench>
	<gtLRequirement: 'agent-workbench/request-9.12 a settings.json without the key of a setting leaves that setting at its default, with no refusal: the Preferred run mode is Terminal and the Claude Code memory of new work sessions Claude''s default'>
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'maxRunningImages' put: 3;
					yourself).
	self assert: aWorkbench lease acquire.
	self assert: aWorkbench settings maxRunningImages equals: 3.
	self
		assert: (GtLWorkbenchSettings all
				select: [ :each | (aWorkbench settingsFile refusedValueOf: each key) notNil ])
				isEmpty.
	self assert: aWorkbench settings preferredRunMode equals: #terminal.
	self assert: aWorkbench settings memoryOfNewWorkSessions isNil.
	aWorkbench lease release.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aSettingsWriteTheFileSystemRefusesIsAnsweredAndTheQuitPolicyStillStops [
	"A write of settings.json that the file system refuses is answered with the reason, and the values in memory stay. The quit policy then still runs Stop all: its one-shot override stays on, and the monitor's errors say why."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-22 the quit policy, a person''s standing choice, confirms the shutdowns of the quit, and only of the quit'>
	| aWorkSession aWorkbench aFile aReason anActivation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aFile := aWorkbench layout root / 'settings.json'.
	aFile ensureDelete.
	aFile ensureCreateDirectory / 'in-the-way'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'x' ].
	aReason := aWorkbench writeSettings: {#maxRunningImages -> 4} asDictionary.
	self assert: (aReason beginsWith: 'settings.json could not be written: ').
	self
		assert: aWorkbench settings maxRunningImages
		equals: GtLWorkbenchSettings new maxRunningImages.
	aWorkbench settings at: #stopAllAtNextQuit put: true.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aWorkbench layout root parent / 'workbench-image'.
	self assert: anActivation applyQuitPolicy isEmpty.
	self assert: aWorkSession submissions lastOperation label equals: 'Shut down'.
	self assert: aWorkSession submissions lastOperation isRefused not.
	self
		assert: (aWorkSession system host processes processesOfKind: #image) isEmpty.
	self assert: aWorkbench settings stopAllAtNextQuit.
	self
		assert: (aWorkbench monitor errors last value
				beginsWith: 'the quit policy could not turn off Stop work sessions at the next quit only: settings.json could not be written: ').
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aToolsPortInUseIsRefusedAndTheFormerPortServesAgain [
	"The server binds its port in a process of its own, where a port in use is no error its starter sees. A port another process holds is refused before the running server stops; a start that does not end listening (another process bound the port meanwhile) is refused too, and the settings and the server get the former port back."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a setting the workbench sets itself (the Bedrock settings, the workbench MCP tools'' port, the one-shot quit override) changes only when settings.json is written, and the tools'' port is refused when its setting refuses it'>
	| aWorkbench aService aServer theRefusals |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aService := aWorkbench workbenchMcpToolsService.
	aServer := GtLExampleMcpServer new.
	aService server: aServer.
	aService startOnPort: 8349.
	aWorkbench system host processes holdPortByForeignProcess: 8350.
	aServer failToListenOn: 8351.
	theRefusals := #(8350 8351)
			collect: [ :aPort | 
				[ aService startOnPort: aPort.
				nil ] on: Error do: [ :anError | anError return: anError messageText ] ].
	self
		assert: theRefusals
		equals: {'port 8350 is in use by another process; the workbench MCP tools keep serving on port 8349'.
				'the workbench MCP tools could not listen on port 8351; the workbench MCP tools keep serving on port 8349'}.
	self assert: aServer isRunning.
	self assert: aServer port equals: 8349.
	self assert: aWorkbench settings workbenchMcpToolsPort equals: 8349.
	self assert: aService stop isNil.
	aWorkbench lease release.
	^ theRefusals
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aToolsPortItsSettingRefusesLeavesTheServerAsItWas [
	"Serve workbench MCP tools on a port that is no port (above 65535, or a text) is refused before the running server stops: it keeps serving on its port, the refusal says so, and settings.json keeps that port. Stop answers nil once the port is forgotten."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a setting the workbench sets itself (the Bedrock settings, the workbench MCP tools'' port, the one-shot quit override) changes only when settings.json is written, and the tools'' port is refused when its setting refuses it'>
	| aWorkbench theRefusals |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService startOnPort: 8349.
	theRefusals := #(70000 0 'eighty')
			collect: [ :aPort | 
				[ aWorkbench workbenchMcpToolsService startOnPort: aPort.
				nil ] on: Error do: [ :anError | anError return: anError messageText ] ].
	self
		assert: theRefusals
		equals: {'Port of the workbench MCP tools: 70000, not a port from 1 to 65535; the workbench MCP tools keep serving on port 8349'.
				'Port of the workbench MCP tools: 0, not a port from 1 to 65535; the workbench MCP tools keep serving on port 8349'.
				'Port of the workbench MCP tools: ''eighty'', not a port from 1 to 65535; the workbench MCP tools keep serving on port 8349'}.
	self assert: aWorkbench workbenchMcpToolsService server isRunning.
	self assert: aWorkbench workbenchMcpToolsService port equals: 8349.
	self
		assert: (GtLWorkbench root: aWorkbench layout root system: aWorkbench system) settings
				workbenchMcpToolsPort
		equals: 8349.
	self assert: aWorkbench workbenchMcpToolsService stop isNil.
	self assert: aWorkbench settings workbenchMcpToolsPort isNil.
	aWorkbench lease release.
	^ theRefusals
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> aValueOfTheWrongKindIsRefusedNotRaised [
	"A value of another kind than its setting's type converts, such as a text for a duration, is refused with the reason, as a value its type refuses is."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a setting the workbench sets itself (the Bedrock settings, the workbench MCP tools'' port, the one-shot quit override) changes only when settings.json is written, and the tools'' port is refused when its setting refuses it'>
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self
		assert: (aWorkbench problemOfSettings: {#saveTimeout -> 'x'} asDictionary)
		equals: 'Save timeout (s): ''x'', not a duration in seconds'.
	self
		assert: (aWorkbench writeSettings: {#saveTimeout -> 'x'} asDictionary)
		equals: 'Save timeout (s): ''x'', not a duration in seconds'.
	self
		assert: (aWorkbench problemOfSettings: {#saveTimeout -> 7 seconds} asDictionary) isNil.
	^ aWorkbench
]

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
GtLWorkbenchSettingsExamples >> everySettingRefusesAValueOfAKindItsTypeDoesNotTake [
	"Every setting refuses a value of a kind its type does not take, also one that has no JSON, with a text that prints the value, and settings.json is not written."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a setting the workbench sets itself (the Bedrock settings, the workbench MCP tools'' port, the one-shot quit override) changes only when settings.json is written, and the tools'' port is refused when its setting refuses it'>
	| aWorkbench theRefusals |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theRefusals := GtLWorkbenchSettings all
			collect: [ :aSetting | 
				| aRefusal |
				aRefusal := aWorkbench
						writeSettings: {aSetting key -> Object new} asDictionary.
				self
					assert: (aRefusal notNil and: [ aRefusal beginsWith: aSetting label , ': an Object, ' ])
					description: [ aSetting key , ' answers ' , aRefusal printString ].
				aRefusal ].
	self
		assert: (aWorkbench problemOfSettings: {#maxRunningImages -> Color red} asDictionary)
		equals: 'Running images at most: Color red, not a whole number above 0'.
	self assert: aWorkbench layout settingsFile exists not.
	^ theRefusals
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> everySettingRoundTripsThroughSettingsJson [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 agent-workbench/request-7.7 agent-workbench/request-9.12 agent-workbench/request-9.17 agent-workbench/request-10.15 agent-workbench/request-12.5 agent-workbench/request-14.4 agent-workbench/request-6.10 every setting is one object of one list, with its type, label and key in settings.json; a value typed for each one survives the write and the read, and the keys are the ones settings.json always had, with the Bedrock settings of and the three port ranges of, ''s first release with the workbench, and ''s skill pages of the workbench agent; the types each agent offers (Claude settings types for Claude Code, sign-in types for Codex) are a setting of settings.json (claudeSetupTypes, codexSetupTypes), and so are whether new Codex runs in Terminal write the workbench''s hooks (codexWritesHooks) and skip their review (codexBypassesHookTrust), the Claude folder new requests start from (claudeFolder), the GT release of new agent images (releaseOfNewImages) the run mode new work sessions prefer (preferredRunMode) the memory of new work sessions (memoryOfNewWorkSessions) and the agent folder new work sessions share (defaultSharedAgentFolder), and how long the end of an operation waits for the monitor''s next probe (endHookTimeoutSeconds)'>
	| theSettings aSettings theTexts aReadBack |
	theSettings := GtLWorkbenchSettings all.
	self
		assert: (theSettings collect: [ :each | each jsonKey ]) asSet
		equals: #('mcpPortRange' 'controlPortRange' 'otherPortRange' 'imageStartTimeoutSeconds' 'agentLaunchTimeoutSeconds' 'adapterInstallTimeoutSeconds' 'channelTimeoutSeconds' 'monitorPeriodSeconds' 'transcriptPeriodSeconds' 'maxRunningImages' 'stopWorkSessionsOnQuit' 'stopAllAtNextQuit' 'stopTimeoutSeconds' 'terminateTimeoutSeconds' 'endHookTimeoutSeconds' 'stopAllTimeoutSeconds' 'saveTimeoutSeconds' 'probeTimeoutSeconds' 'unresponsiveAfterSeconds' 'heartbeatPeriodSeconds' 'transcriptChunksPerTick' 'backgroundPriority' 'workbenchMcpToolsPort' 'workbenchAgentFolder' 'agentHome' 'claudeFolder' 'bedrockAwsProfile' 'bedrockAwsRegion' 'bedrockModelIds' 'bedrockAuthRefreshCommand' 'firstReleaseWithWorkbench' 'releaseOfNewImages' 'workbenchAgentSkillPages' 'claudeSetupTypes' 'codexSetupTypes' 'codexWritesHooks' 'codexBypassesHookTrust' 'writesBeaconLogs' 'preferredRunMode' 'memoryOfNewWorkSessions' 'defaultSharedAgentFolder')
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
	aReadBack := GtLWorkbenchSettingsFile new
			settingsOfDictionary: (NeoJSONReader fromString: (NeoJSONWriter toString: aSettings asDictionary)).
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
	"An image takes its heartbeat period from the workbench image's setting at its next start: settings.json keeps it, and the startup script, still one statement, passes it to the startup."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 the heartbeat period as a setting'>
	| aWorkSession aScript aRead |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession workbench settings at: #heartbeatPeriod put: 3 seconds.
	aScript := (GtLStartupScript workSession: aWorkSession) write contents.
	self
		assert: (aScript includesSubstring: 'asFileReference heartbeatPeriod: 3 seconds ]').
	self assert: (RBParser parseExpression: aScript) isSequence not.
	aRead := GtLWorkbenchSettingsFile new
			settingsOfDictionary: aWorkSession workbench settings asDictionary.
	self assert: aRead heartbeatPeriod equals: 3 seconds.
	self
		assert: GtLWorkbenchSettings new heartbeatPeriod
		equals: GtLAgentImageStartup heartbeatPeriod.
	^ aScript
]

{ #category : 'examples - settings' }
GtLWorkbenchSettingsExamples >> readOnlyWorkbenchImageRefusesASettingChange [
	"Only the lease holder writes settings.json. A workbench image without the lease refuses the change when its plan is made, as every operation on the workbench target, with the lease's reason, by the rule plan refusal and before its submit."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-11.4 agent-workbench/rule-3 a settings change is gated by the lease: a workbench image without it refuses with the reason and settings.json keeps its value'>
	| aSecond aSetting aChange |
	aSecond := GtLWorkbenchExamples new secondWorkbenchImageOnTheSameRootIsReadOnly.
	aSetting := GtLWorkbenchSettings all
			detect: [ :each | each key = #maxRunningImages ].
	aChange := aSecond change: aSetting to: '99'.
	self assert: aChange isRefused.
	self assert: aChange reason equals: aSecond lease refusalReasonAtAdmission.
	self
		assert: (aChange reason
				includesSubstring: 'another GT image manages these work sessions').
	self
		assert: aChange refusingRuleName
		equals: GtLOperationAdmission planRefusalRuleName.
	self assert: aChange refusingPhase equals: 'before submit'.
	self assert: aSecond readSettings maxRunningImages ~= 99.
	^ aChange
]

{ #category : 'examples - activation' }
GtLWorkbenchSettingsExamples >> settingsReadBackWithUnknownKeys [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 settings persist in settings.json; readers keep unknown keys'>
	| aWorkbench aFile aReread |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFile := aWorkbench layout settingsFile.
	aFile ensureCreateFile.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'maxRunningImages' put: 2;
				at: 'stopWorkSessionsOnQuit' put: true;
				at: 'monitorPeriodSeconds' put: 7;
				at: 'futureKey' put: 'kept';
				yourself)
		toFile: aFile.
	aReread := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	self assert: aReread settings maxRunningImages equals: 2.
	self assert: aReread settings stopWorkSessionsOnQuit.
	self assert: aReread settings monitorPeriod equals: 7 seconds.
	self assert: aReread settings imageStartTimeout equals: 120 seconds.
	aReread settings at: #stopAllAtNextQuit put: true.
	aReread saveSettings.
	self
		assert: ((GtLCanonicalJson readFile: aFile) at: 'futureKey')
		equals: 'kept'.
	self assert: ((GtLCanonicalJson readFile: aFile) at: 'stopAllAtNextQuit').
	^ aReread settings
]

{ #category : 'examples' }
GtLWorkbenchSettingsExamples >> settingsTheWorkbenchSetsItselfChangeOnlyWhenSettingsJsonIsWritten [
	"The Bedrock settings, the workbench MCP tools' port and the one-shot quit override are set by the workbench itself, not by a change of the Settings view. Over a settings.json that is never written (one that cannot be read) none of them changes, the tools are not served, the quit policy says why its override stays on, and the file stays as it was."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-2 a setting the workbench sets itself (the Bedrock settings, the workbench MCP tools'' port, the one-shot quit override) changes only when settings.json is written, and Serve workbench MCP tools is refused when settings.json cannot be written'>
	| aRoot aWorkbench aProblem anActivation aRefusal |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'maxRunningImages' put: 3;
					yourself).
	aRoot := aWorkbench layout root.
	(aRoot / 'settings.json')
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"maxRunningImages": 3,' ].
	aWorkbench := GtLWorkbench root: aRoot system: aWorkbench system.
	aProblem := aWorkbench settingsFile readProblem.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aRefusal := [ aWorkbench workbenchMcpToolsService startOnPort: 8349.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self assert: aRefusal equals: aProblem , '; no workbench MCP tools are served'.
	self assert: aWorkbench workbenchMcpToolsService server isRunning not.
	self assert: aWorkbench settings workbenchMcpToolsPort isNil.
	self
		assert: (aWorkbench
				useBedrockSettingsOf: (GtLBedrockClaudeSetup new
						awsRegion: 'eu-north-1';
						yourself))
		equals: aProblem.
	self
		assert: aWorkbench settings bedrockAwsRegion
		equals: GtLWorkbenchSettings new bedrockAwsRegion.
	aWorkbench settings at: #stopAllAtNextQuit put: true.
	anActivation := GtLWorkbenchActivation
			workbench: aWorkbench
			imageDirectory: aRoot parent / 'workbench-image'.
	self assert: anActivation applyQuitPolicy isEmpty.
	self assert: aWorkbench settings stopAllAtNextQuit.
	self
		assert: aWorkbench monitor errors last value
		equals: 'the quit policy could not turn off Stop work sessions at the next quit only: '
				, aProblem.
	self
		assert: (aRoot / 'settings.json') contents
		equals: '{"maxRunningImages": 3,'.
	aWorkbench lease release.
	^ aWorkbench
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
		GtLPortSettingType -> '8349'.
		GtLBooleanSettingType -> 'true'.
		GtLPortRangeSettingType -> '8640-8659'.
		GtLPathSettingType -> '/tmp/agent-home'.
		GtLHomePathSettingType -> '~/.claude-custom'.
		GtLTextSettingType -> 'gt-dev'.
		GtLReleaseChoiceSettingType -> 'workbenchImage'.
		GtLRunModeSettingType -> 'acp'.
		GtLMemorySettingType -> 'team'.
		GtLSharedAgentFolderSettingType -> 'team'.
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
		assert: (aWorkbench settingsFile refusedValueOf: #mcpPortRange)
		equals: 'settings.json has "8300-8349", not two ports from 1024 to 65535, low first, such as [8300, 8349]: the default 8300-8349 is used and written at the next save'.
	self assert: (aWorkbench settingsFile refusedValueOf: #controlPortRange) notNil.
	self assert: (aWorkbench settingsFile refusedValueOf: #otherPortRange) notNil.
	anElement := GtLSettingEditorElement
			setting: (GtLWorkbenchSettings all detect: [ :each | each key = #mcpPortRange ])
			workbench: aWorkbench.
	aRefusal := anElement childWithId: #'refusal-mcpPortRange'.
	self assert: aRefusal visibility equals: BlVisibility visible.
	self
		assert: aRefusal text asString
		equals: (aWorkbench settingsFile refusedValueOf: #mcpPortRange).
	aWorkbench monitor probePortRange.
	self assert: aWorkbench monitor lastListeningPorts isEmpty.
	aWorkbench settings at: #bedrockAwsRegion put: 'eu-central-1'.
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
		assert: ((aWorkbench settingsFile refusedValueOf: #writesBeaconLogs)
				beginsWith: 'settings.json has "yes", not true or false: ').
	self
		assert: ((aWorkbench settingsFile refusedValueOf: #maxRunningImages)
				beginsWith: 'settings.json has "three", not a whole number above 0: ').
	self
		assert: ((aWorkbench settingsFile refusedValueOf: #transcriptChunksPerTick)
				beginsWith: 'settings.json has -1, not a whole number above 0: ').
	self
		assert: ((aWorkbench settingsFile refusedValueOf: #stopTimeout)
				beginsWith: 'settings.json has 0, not a positive number of seconds: ').
	self
		assert: ((aWorkbench settingsFile refusedValueOf: #probeTimeout)
				beginsWith: 'settings.json has "soon", not a positive number of seconds: ').
	self assert: aWorkbench lease acquire.
	aWorkbench settings at: #bedrockAwsRegion put: 'eu-central-1'.
	aWorkbench
		lepiterDatabase: LeDatabase new;
		addProfile: GtLWorkbenchExamples new fakeProfile.
	aCreate := aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkbench lease release.
	^ aSettings
]
