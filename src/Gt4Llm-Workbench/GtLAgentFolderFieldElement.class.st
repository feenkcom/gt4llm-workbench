"
I am the Agent folder section of the New session form: which folder the agent runs in, and what the workbench writes into it.

The folder choices are the agent folder policies ({{gtClass:GtLAgentFolderPolicy}}), offered through {{gtClass:GtLFormChoices}}: a new folder, one inside the work session's folder, or an existing folder whose path is typed. Under them is the field of the configuration parts ({{gtClass:GtLConfigurationPartsFieldElement}}).
"
Class {
	#name : 'GtLAgentFolderFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'folderChoices',
		'folderEditor',
		'configurationPartsField'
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
			onChange: [ :aString | request useAgentFolderChoice: #existingFolder text: aString ].
	self
		addChildren: {(self newCaption: 'Which folder the agent runs in') margin: (BlInsets top: 0).
				folderChoices.
				folderEditor.
				self newCaption: 'Configuration of the agent folder'}
]

{ #category : 'updating' }
GtLAgentFolderFieldElement >> refreshFields [
	| aPolicy |
	aPolicy := request agentFolderPolicy.
	self selectChoice: aPolicy formChoice in: folderChoices.
	folderEditor
		text: aPolicy formText;
		visibility: (self visibleIf: aPolicy hasFormText).
	configurationPartsField refreshFor: request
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
	aRequest skillSources
		ifNotEmpty: [ :theSkills | theParts add: theSkills size printString , ' skill folders' ].
	^ ' · ' join: theParts
]
