"
I am the Configuration field of the New session form: the parts the profile chose for the agent folder, and the skill folders to copy (one path per line). Nothing comes from the user's own ~/.claude unless a path names it.
"
Class {
	#name : 'GtLConfigurationPartsFieldElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'request',
		'onEdit',
		'partsLabel',
		'skillsEditor',
		'suppressed',
		'skillsCaption'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLConfigurationPartsFieldElement class >> onEdit: aBlock [
	^ self new setOnEdit: aBlock
]

{ #category : 'private' }
GtLConfigurationPartsFieldElement >> partsText [
	^ request draftSpec configurationParts
		ifEmpty: [ 'Configuration parts: none' ]
		ifNotEmpty: [ :theParts | 
			'Configuration parts: '
				, (', ' join: (theParts collect: [ :each | each label ])) ]
]

{ #category : 'updating' }
GtLConfigurationPartsFieldElement >> refreshFor: aRequest [
	"A field an earlier version of this code made has no caption of its own for the skill folders."

	request := aRequest.
	partsLabel text: self partsText.
	skillsCaption ifNotNil: [ skillsCaption text: self skillsCaptionText ].
	suppressed := true.
	[ skillsEditor text: (String lf join: aRequest skillSources) ]
		ensure: [ suppressed := false ]
]

{ #category : 'initialization' }
GtLConfigurationPartsFieldElement >> setOnEdit: aBlock [
	onEdit := aBlock.
	suppressed := false.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 4.
	partsLabel := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new foreground: Color gray);
			id: #configurationParts;
			text: ''.
	skillsCaption := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
			id: #skillFoldersCaption;
			text: 'Skill folders to copy (one path per line)'.
	skillsEditor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 4);
			hMatchParent;
			vFitContent;
			id: #skillFolders;
			text: ''.
	skillsEditor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | suppressed ifFalse: [ self skillFoldersChanged: skillsEditor text asString ] ].
	self
		addChildren: {partsLabel.
				skillsCaption.
				skillsEditor}
]

{ #category : 'private' }
GtLConfigurationPartsFieldElement >> skillFoldersChanged: aString [
	request
		skillSources: ((aString lines collect: [ :each | each trimBoth ])
				reject: [ :each | each isEmpty ]).
	partsLabel text: self partsText.
	onEdit value
]

{ #category : 'private' }
GtLConfigurationPartsFieldElement >> skillsCaptionText [
	"Where the agent kind reads skills; Claude Code's folder when there is no agent yet, as the parts write then."

	| aFolder |
	aFolder := request agentKind
			ifNil: [ '.claude/skills' ]
			ifNotNil: [ :aKind | aKind skillsFolder ].
	^ aFolder
		ifNil: [ 'Skill folders to copy (one path per line; this agent reads no skills, so none is copied)' ]
		ifNotNil: [ 'Skill folders to copy into ' , aFolder , ' (one path per line)' ]
]
