"
I am the settings an agent starts with in a work session, such as its model; each agent kind has its own subclass for the rest.

{{gtClass:GtLClaudeCodeSettings}} and {{gtClass:GtLCodexSettings}} are persisted in the spec ({{gtClass:GtLWorkSessionSpec}}) as typed records ({{gtClass:GtLTypedRecord}}), and an agent kind answers its own with {{gtMethod:GtLAgentKind>>#settings}}. I give the protocol every launch path and view needs, mostly with the agent's setup type, because what is passed may depend on it:
- {{gtMethod:GtLAgentSettings>>#commandLineArgumentsFor:}} for a Terminal launch, {{gtMethod:GtLAgentSettings>>#acpRequestEntriesFor:}} and acpModeId for an ACP launch, and environmentEntries
- summaryTextFor:, the rows of the Settings view, the notes and the problems
- the header's fields (sessionPairsIn:next:, sessionOptionsIn:) and liveOptionIds, the options of the ACP adapter whose live change is kept for the next run
- {{gtMethod:GtLAgentSettings>>#actsWithoutAsking}}: each agent's own autonomy setting, read the same way for all
"
Class {
	#name : 'GtLAgentSettings',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'model'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLAgentSettings class >> isAbstract [
	^ self == GtLAgentSettings
]

{ #category : 'acp' }
GtLAgentSettings >> acpModeId [
	"The ACP session mode a run of these settings starts in, in the adapter's spelling; nil when it is left to the agent."

	^ self subclassResponsibility
]

{ #category : 'properties' }
GtLAgentSettings >> acpReadOnlyRowsIn: anAcpSessionProperties [
	"Rows of mine a live ACP session shows but cannot change."

	^ #()
]

{ #category : 'converting' }
GtLAgentSettings >> acpRequestEntriesFor: aSetup [
	"What the ACP request of a launch carries for me, with the agent's setup type aSetup."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLAgentSettings >> actsWithoutAsking [
	"Whether the agent acts without asking for permission: a neutral reading of each agent's own autonomy setting."

	^ self subclassResponsibility
]

{ #category : 'converting' }
GtLAgentSettings >> commandLineArgumentsFor: aSetup [
	"The flags a Terminal launch passes for me, with the agent's setup type aSetup."

	^ self subclassResponsibility
]

{ #category : 'properties' }
GtLAgentSettings >> copyWithModel: aModel [
	"A copy with only the model changed: the other fields stay, such as Claude Code's context size."

	^ self copy
		model: aModel;
		yourself
]

{ #category : 'converting' }
GtLAgentSettings >> environmentEntries [
	^ #()
]

{ #category : 'properties' }
GtLAgentSettings >> liveOptionIds [
	"The ids of the adapter's options that are my settings too: a live change of one is kept for the next run."

	^ #()
]

{ #category : 'properties' }
GtLAgentSettings >> livePairsIn: anAcpSessionProperties [
	"My fields as the header's pairs while the adapter's live options are known."

	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLAgentSettings >> memorySummaryPartsIn: aLayoutOrNil [
	"What the summary of the agent's section says of its memory, whose row is there (GtLCodingAgentKind>>#setupSectionSummaryOf:); nothing for an agent whose memory has no choice."

	^ #()
]

{ #category : 'accessing' }
GtLAgentSettings >> model [
	^ model
]

{ #category : 'accessing' }
GtLAgentSettings >> model: aStringOrNil [
	model := (aStringOrNil isNil or: [ aStringOrNil trimBoth isEmpty ])
			ifFalse: [ aStringOrNil trimBoth ]
]

{ #category : 'validating' }
GtLAgentSettings >> notesFor: aSetup [
	^ #()
]

{ #category : 'properties' }
GtLAgentSettings >> sessionOptionsIn: anAgentSessionProperties [
	"My fields shaped as ACP configuration options, for the header's form."

	^ self subclassResponsibility
]

{ #category : 'properties' }
GtLAgentSettings >> sessionPairsIn: anAgentSessionProperties next: aNextSettingsOrNil [
	"My fields as the header's pairs, with the next run's value where aNextSettingsOrNil differs."

	^ self subclassResponsibility
]

{ #category : 'views' }
GtLAgentSettings >> settingRows [
	^ self subclassResponsibility
]

{ #category : 'views' }
GtLAgentSettings >> settingRowsFor: aSpec [
	^ self settingRows
]

{ #category : 'views' }
GtLAgentSettings >> settingsViewIn: aView rows: aBlock [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLAgentSettings >> summaryText [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLAgentSettings >> summaryTextBesideSetup: aSetupOrNil [
	"As summaryTextFor:, without what the text of aSetupOrNil says already, for a summary that names both."

	^ self summaryTextFor: aSetupOrNil
]

{ #category : 'printing' }
GtLAgentSettings >> summaryTextFor: aSetupOrNil [
	"What I pass to the agent, in one line, under aSetupOrNil, the setup of the agent kind (nil: all of me)."

	^ self summaryText
]
