"
I am what the workbench tools say about one profile: the name launchWorkSession takes and what a work session of it starts.

I tell the agent the profile's image source, agent (claude, codex, or none for an image only) and run mode, for Claude Code the Claude folder it runs with (its login, and the conversations continueConversation can find), and whether launchWorkSession or the New session form uses it by default. The comments of my Magritte descriptions explain to the agent the fields that need it.
"
Class {
	#name : 'GtLProfileSummary',
	#superclass : 'Object',
	#instVars : [
		'name',
		'description',
		'imageSource',
		'agent',
		'isDefault',
		'isQuickStart',
		'runMode',
		'claudeFolder'
	],
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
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
GtLProfileSummary >> isDefault [
	^ isDefault
]

{ #category : 'magritte' }
GtLProfileSummary >> isDefaultDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'Default of New session';
		accessor: #isDefault
]

{ #category : 'accessing' }
GtLProfileSummary >> isQuickStart [
	^ isQuickStart
]

{ #category : 'magritte' }
GtLProfileSummary >> isQuickStartDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'Default of launchWorkSession';
		accessor: #isQuickStart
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
GtLProfileSummary >> runMode [
	^ runMode
]

{ #category : 'magritte' }
GtLProfileSummary >> runModeDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Run mode';
		accessor: #runMode;
		comment: 'terminal or acp, as launchWorkSession''s runMode takes it, or detached for an agent the workbench does not launch; absent without an agent.'
]

{ #category : 'initialization' }
GtLProfileSummary >> setProfile: aProfile in: aWorkbench [
	name := aProfile name.
	description := aProfile description.
	imageSource := aProfile template imageSource label.
	agent := aProfile hasAgent
			ifTrue: [ aProfile template agentKind class toolName ]
			ifFalse: [ 'none' ].
	runMode := aProfile hasAgent
			ifTrue: [ aProfile template launchMode formChoice asString ].
	claudeFolder := (GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
			claudeFolderText.
	isDefault := aProfile == aWorkbench defaultProfile.
	isQuickStart := aProfile == aWorkbench quickStartProfile
]
