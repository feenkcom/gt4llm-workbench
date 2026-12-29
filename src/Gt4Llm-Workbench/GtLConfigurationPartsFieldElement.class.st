"
I am the field of the New session form's Agent folder section that shows the configuration parts and edits the skill folders to copy.

I show, as ""Configuration parts: …"", the parts the request writes into the agent folder ({{gtClass:GtLAgentConfigurationPart}}, mostly chosen by the profile), and an editor of the skill folders to copy, one path per line, into the folder where the agent reads its skills. The paths become one {{gtClass:GtLSkillsPart}} of the request ({{gtMethod:GtLWorkSessionRequest>>#skillSources:}}); no skill comes from the user's own folders unless a path names it. An agent that reads no skills gets none, and my caption says so.
"
Class {
	#name : 'GtLConfigurationPartsFieldElement',
	#superclass : 'GtLRequestFieldElement',
	#instVars : [
		'partsLabel',
		'skillsEditor',
		'skillsCaption'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLConfigurationPartsFieldElement >> initialize [
	super initialize.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 4.
	partsLabel := BrLabel new
			aptitude: GtLTextStyles greyLabelAptitude;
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
GtLConfigurationPartsFieldElement >> partsText [
	^ request draftSpec configurationParts
		ifEmpty: [ 'Configuration parts: none' ]
		ifNotEmpty: [ :theParts | 
			'Configuration parts: '
				, (', ' join: (theParts collect: [ :each | each label ])) ]
]

{ #category : 'updating' }
GtLConfigurationPartsFieldElement >> refreshFields [
	partsLabel text: self partsText.
	skillsCaption text: self skillsCaptionText.
	skillsEditor text: (String lf join: request skillSources)
]

{ #category : 'private' }
GtLConfigurationPartsFieldElement >> skillFoldersChanged: aString [
	request
		skillSources: ((aString lines collect: [ :each | each trimBoth ])
				reject: [ :each | each isEmpty ]).
	partsLabel text: self partsText.
	self validateForm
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
