"
I am what an agent kind's own settings have in common: the model, a one-line summary, the command-line arguments and the ACP request entries of a launch, its environment entries and notes, the header's fields, and whether the agent acts without asking. Each agent has its own subclass with its other settings; a kind answers its settings with settings.
"
Class {
	#name : 'GtLAgentSettings',
	#superclass : 'GtLWorkbenchStrategy',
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
