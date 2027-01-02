"
I am what the workbench MCP tools say about one profile: the name launchWorkSession takes and what a work session of it starts.

I tell the agent the profile's image source, for a GT release the tag a work session of it takes now and where that comes from (release), its agent (claude, codex, or none for an image only) and run mode, for Claude Code the Claude folder it runs with (its login, and the conversations continueConversation can find), and whether it is the quick-start profile, the one launchWorkSession and the New session form start from (isQuickStart). The comments of my Magritte descriptions explain to the agent the fields that need it.
"
Class {
	#name : 'GtLProfileSummary',
	#superclass : 'Object',
	#instVars : [
		'name',
		'description',
		'imageSource',
		'release',
		'agent',
		'isQuickStart',
		'launchRunMode',
		'claudeFolder'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'instance creation' }
GtLProfileSummary class >> of: aProfile in: aWorkbench [
	^ self new setProfile: aProfile in: aWorkbench
]

{ #category : 'accessing' }
GtLProfileSummary >> agent [
	^ agent
]

{ #category : 'magritte' }
GtLProfileSummary >> agentDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Agent';
		accessor: #agent;
		comment: 'claude (Claude Code) or codex (Codex), as launchWorkSession''s agent takes it; none: an image only, which launchWorkSession starts with noAgent true.'
]

{ #category : 'accessing' }
GtLProfileSummary >> claudeFolder [
	^ claudeFolder
]

{ #category : 'magritte' }
GtLProfileSummary >> claudeFolderDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Claude folder';
		accessor: #claudeFolder;
		comment: 'For Claude Code, the Claude folder a work session of the profile runs with, ~/… inside the agent''s HOME: its login and the conversations continueConversation finds; absent for another agent.'
]

{ #category : 'accessing' }
GtLProfileSummary >> description [
	^ description
]

{ #category : 'magritte' }
GtLProfileSummary >> descriptionDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Description';
		accessor: #description
]

{ #category : 'accessing' }
GtLProfileSummary >> imageSource [
	^ imageSource
]

{ #category : 'magritte' }
GtLProfileSummary >> imageSourceDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Image source';
		accessor: #imageSource
]

{ #category : 'accessing' }
GtLProfileSummary >> isQuickStart [
	^ isQuickStart
]

{ #category : 'magritte' }
GtLProfileSummary >> isQuickStartDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'Default of New session and launchWorkSession';
		accessor: #isQuickStart
]

{ #category : 'accessing' }
GtLProfileSummary >> launchRunMode [
	^ launchRunMode
]

{ #category : 'magritte' }
GtLProfileSummary >> launchRunModeDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Run mode of a launch';
		accessor: #launchRunMode;
		comment: 'where launchWorkSession with this profile and no runMode runs its agent now: the workbench''s Preferred run mode (terminal or acp) when the agent can run in it, else the first run mode the agent can run in. A profile names no run mode; absent without an agent.'
]

{ #category : 'magritte' }
GtLProfileSummary >> llmRawDataViewFor: aDataView [
	<gtLlmDataView>
	^ aDataView magritteObject: [ self ]
]

{ #category : 'accessing' }
GtLProfileSummary >> name [
	^ name
]

{ #category : 'magritte' }
GtLProfileSummary >> nameDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Name';
		accessor: #name;
		comment: 'The profileName that launchWorkSession takes.';
		beRequired
]

{ #category : 'printing' }
GtLProfileSummary >> printOn: aStream [
	aStream nextPutAll: name
]

{ #category : 'accessing' }
GtLProfileSummary >> release [
	^ release
]

{ #category : 'magritte' }
GtLProfileSummary >> releaseDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Release';
		accessor: #release;
		comment: 'For a GT release, the tag a new work session of the profile downloads now and where it comes from: the latest release on GitHub, the workbench image''s own (also while the latest is not known) or a fixed tag; absent for another image source. launchWorkSession''s releaseTag chooses otherwise.'
]

{ #category : 'initialization' }
GtLProfileSummary >> setProfile: aProfile in: aWorkbench [
	| aRequest |
	name := aProfile name.
	description := aProfile description.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	imageSource := aRequest resolvedImageSource label.
	release := aProfile template imageSource formChoice = #release
			ifTrue: [ aRequest draftSpec imageSource captionIn: aWorkbench ].
	agent := aProfile hasAgent
			ifTrue: [ aProfile template agentKind class toolName ]
			ifFalse: [ 'none' ].
	launchRunMode := aProfile hasAgent
			ifTrue: [ aRequest startingRunModeChoice asString ].
	claudeFolder := aRequest claudeFolderText.
	isQuickStart := aProfile == aWorkbench quickStartProfile
]
