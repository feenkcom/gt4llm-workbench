"
I am the Agent folder section of the New session form: which folder the agent runs in, and what the workbench writes into it.

The folder choices are the agent folder policies ({{gtClass:GtLAgentFolderPolicy}}), offered through {{gtClass:GtLFormChoices}}: a new folder, one inside the work session's folder, a shared folder whose name is typed, or an existing folder whose path is typed. While the request shares a folder, I list the agent folders other work sessions use, with their titles and names, and a click chooses one ({{gtMethod:GtLAgentFolderFieldElement>>#refreshFoldersInUseFor:}}). My note says with whom the folder is shared and how its configuration is written; the request's notes say when the folder is inside a git repository or runs with another Claude folder or Codex home than the other users'. Under them is the field of the configuration parts ({{gtClass:GtLConfigurationPartsFieldElement}}).
"
Class {
	#name : 'GtLAgentFolderFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'folderChoices',
		'folderEditor',
		'configurationPartsField',
		'folderNote',
		'foldersInUseCaption',
		'foldersInUsePane'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLAgentFolderFieldElement >> configurationPartsField [
	^ configurationPartsField
]

{ #category : 'initialization' }
GtLAgentFolderFieldElement >> initialize [
	super initialize.
	folderChoices := self
			newChoices: (GtLFormChoices choicesUnder: GtLAgentFolderPolicy)
			onSelect: [ :aChoice | request useAgentFolderChoice: aChoice text: '' ].
	folderEditor := self
			newEditor: #agentFolder
			onChange: [ :aString | request useAgentFolderChoice: request agentFolderPolicy formChoice text: aString ].
	foldersInUseCaption := self
			newCaption: 'In use'
			hint: 'by other work sessions; a click shares one'.

	foldersInUsePane := BrVerticalPane new
			id: #'agent-folders-in-use';
			hMatchParent;
			vFitContent.
	folderNote := self newNote: #'agent-folder-note'.
	self
		addChildren: {(self newCaption: 'Which folder the agent runs in') margin: (BlInsets top: 0).
				folderChoices.
				folderEditor.
				folderNote.
				foldersInUseCaption.
				foldersInUsePane.
				self newCaption: 'Configuration of the agent folder'}
]

{ #category : 'updating' }
GtLAgentFolderFieldElement >> refreshFields [
	| aPolicy |
	aPolicy := request agentFolderPolicy.
	self selectChoice: aPolicy formChoice in: folderChoices.
	self show: aPolicy formText in: folderEditor.
	folderEditor visibility: (self visibleIf: aPolicy hasFormText).
	self note: folderNote text: request agentFolderNoteText.
	self refreshFoldersInUseFor: aPolicy.
	configurationPartsField refreshFor: request
]

{ #category : 'updating' }
GtLAgentFolderFieldElement >> refreshFoldersInUseFor: aPolicy [
	"One button per agent folder that other work sessions with the request's agent use, with their titles and names in a note under it that wraps in a narrow form, while the choice shares a folder: a shared one under agents-shared/ is chosen by its name, any other by its path."

	| theFolders aLayout |
	aLayout := request workbench layout.
	theFolders := aPolicy hasFormText
			ifTrue: [ request workbench agentFoldersInUseBy: request draftSpec agentKind ]
			ifFalse: [ #() ].
	foldersInUseCaption visibility: (self visibleIf: theFolders notEmpty).
	foldersInUsePane
		removeChildren;
		visibility: (self visibleIf: theFolders notEmpty).
	theFolders
		doWithIndex: [ :each :anIndex | 
			| isShared |
			isShared := each key parent
					= (aLayout realFileOf: aLayout sharedAgentsDirectory).
			foldersInUsePane
				addChild: ((self
						newButton: (aLayout textOf: each key)
						id: ('agent-folder-in-use-' , anIndex printString) asSymbol
						action: [ isShared
								ifTrue: [ request useSharedAgentFolder: each key basename ]
								ifFalse: [ request useExistingAgentFolder: each key fullName ].
							self refreshForm ])
						margin: (BlInsets
								top: 0
								right: 4
								bottom: 0
								left: 0);
						yourself);
				addChild: ((self
						newWrappedText: 'used by '
								, (', ' join: (each value collect: [ :aWorkSession | aWorkSession titleAndName ])))
						id: ('agent-folder-in-use-users-' , anIndex printString) asSymbol;
						margin: (BlInsets bottom: 4);
						yourself) ]
]

{ #category : 'initialization' }
GtLAgentFolderFieldElement >> setForm: aForm [
	"The configuration parts are a field of the same form, made once the form is known"

	super setForm: aForm.
	configurationPartsField := GtLConfigurationPartsFieldElement on: aForm.
	self addChild: configurationPartsField
]

{ #category : 'accessing' }
GtLAgentFolderFieldElement >> summaryIn: aRequest [
	| theParts |
	aRequest hasAgent ifFalse: [ ^ 'no agent' ].
	theParts := OrderedCollection with: aRequest agentFolderPolicy summaryText.
	aRequest agentFolderUsersText ifNotEmpty: [ :aText | theParts add: aText ].
	aRequest skillSources
		ifNotEmpty: [ :theSkills | theParts add: theSkills size printString , ' skill folders' ].
	^ ' · ' join: theParts
]
