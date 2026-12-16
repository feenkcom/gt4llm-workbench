"
I am the field of the New session form for the changes to send at start: none, all Epicea changes of the manager, or those after a checkpoint (by name). The profile fills me like the other settings; a choice edits the request's settings through its intention-revealing edits.
"
Class {
	#name : 'GtLSendChangesFieldElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'request',
		'choices',
		'checkpointCaption',
		'checkpointEditor',
		'onChange',
		'suppressed'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLSendChangesFieldElement class >> onChange: aBlock [
	^ self new setOnChange: aBlock
]

{ #category : 'editing' }
GtLSendChangesFieldElement >> checkpointNameChanged: aString [
	(request workbench checkpoints available
		anySatisfy: [ :each | each name = aString ]) ifFalse: [ ^ self ].
	request sendChangesAtStart: aString.
	self settingChanged
]

{ #category : 'updating' }
GtLSendChangesFieldElement >> checkpointText [
	^ request workbench checkpoints available
		ifEmpty: [ 'No checkpoint of this manager session yet: add one in the workbench''s Checkpoints view' ]
		ifNotEmpty: [ :theCheckpoints | 
			'Checkpoint name ('
				, (', ' join: (theCheckpoints collect: [ :each | each name ])) , ')' ]
]

{ #category : 'accessing' }
GtLSendChangesFieldElement >> choice [
	^ ((choices query // BrToggle) all
		detect: [ :each | each isActivated ]
		ifNone: [ nil ])
		ifNotNil: [ :aToggle | (aToggle id asSymbol allButFirst: 'sendChanges-' size) asSymbol ]
]

{ #category : 'editing' }
GtLSendChangesFieldElement >> choose: aChoice [
	aChoice = #none ifTrue: [ request sendNoChangesAtStart ].
	aChoice = #all ifTrue: [ request sendAllChangesAtStart ].
	aChoice = #afterCheckpoint
		ifTrue: [ request workbench checkpoints available
				ifNotEmpty: [ :theCheckpoints | request sendChangesAtStartAfter: theCheckpoints last ] ].
	self settingChanged
]

{ #category : 'initialization' }
GtLSendChangesFieldElement >> initialize [
	super initialize.
	suppressed := false.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 4.
	choices := self newChoices.
	checkpointCaption := BrLabel new
			aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
			hMatchParent;
			text: ''.
	checkpointEditor := self newCheckpointEditor.
	self
		addChildren: {BrLabel new
					aptitude: (BrGlamorousLabelAptitude new
							bold;
							fontSize: 12);
					hMatchParent;
					margin: (BlInsets top: 6);
					text: 'Changes to send at start (the manager''s Epicea changes, replayed at every start of the image)'.
				choices.
				checkpointCaption.
				checkpointEditor}
]

{ #category : 'initialization' }
GtLSendChangesFieldElement >> newCheckpointEditor [
	| anEditor |
	anEditor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			border: (BlBorder paint: Color lightGray width: 1);
			padding: (BlInsets all: 4);
			hMatchParent;
			vFitContent;
			id: #checkpointName;
			text: ''.
	anEditor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | 
			suppressed
				ifFalse: [ self checkpointNameChanged: anEditor text asString trimBoth ] ].
	^ anEditor
]

{ #category : 'initialization' }
GtLSendChangesFieldElement >> newChoices [
	^ BrToggleGroup new
		aptitude: BrGlamorousToggleGroupAptitude new;
		margin: (BlInsets bottom: 4);
		addToggles: ({#none -> 'None'.
				#all -> 'All Epicea changes'.
				#afterCheckpoint -> 'After a checkpoint'}
				collect: [ :aChoice | self newToggle: aChoice ])
]

{ #category : 'initialization' }
GtLSendChangesFieldElement >> newToggle: aChoice [
	^ BrToggle new
		aptitude: BrGlamorousToggleWithLabelAptitude new;
		label: aChoice value;
		id: ('sendChanges-' , aChoice key) asSymbol;
		when: BrToggleActivatedEvent
			do: [ :anEvent | suppressed ifFalse: [ self choose: aChoice key ] ]
]

{ #category : 'updating' }
GtLSendChangesFieldElement >> refreshFor: aRequest [
	| aTransfer |
	request := aRequest.
	aTransfer := request draftSpec codeTransfer
			ifNil: [ GtLNothingAtStartCodeTransfer new ].
	suppressed := true.
	[ (choices query // BrToggle) all
		do: [ :each | 
			each
				activated: each id asSymbol = ('sendChanges-' , aTransfer formChoice) asSymbol ].
	checkpointCaption
		text: self checkpointText;
		visibility: (self visibilityAfterCheckpoint: aTransfer).
	checkpointEditor
		text: aTransfer formText;
		visibility: (self visibilityAfterCheckpoint: aTransfer) ]
		ensure: [ suppressed := false ]
]

{ #category : 'initialization' }
GtLSendChangesFieldElement >> setOnChange: aBlock [
	onChange := aBlock
]

{ #category : 'editing' }
GtLSendChangesFieldElement >> settingChanged [
	"The form validates and refreshes every field, me included."

	onChange value
]

{ #category : 'updating' }
GtLSendChangesFieldElement >> visibilityAfterCheckpoint: aTransfer [
	^ aTransfer formChoice = #afterCheckpoint
		ifTrue: [ BlVisibility visible ]
		ifFalse: [ BlVisibility gone ]
]
