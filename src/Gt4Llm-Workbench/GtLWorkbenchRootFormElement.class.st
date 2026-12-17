"
I am the Workbench folder… form of the Coder of GtLWorkbenchActivation: the folder the image's workbench uses and what decided it, a field for another folder (the folder in use by default), what that folder holds (a workbench and its number of work sessions, or a new folder) or why it is refused, and Enable, or Switch while the workbench is enabled, which says that a switch disables the workbench on the current folder and is refused while its work sessions or operations run. The plain toggle never asks for a folder.
"
Class {
	#name : 'GtLWorkbenchRootFormElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'enablement',
		'inUseLabel',
		'editor',
		'contentsLabel',
		'noteEditor',
		'button',
		'resultLabel'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLWorkbenchRootFormElement class >> enablement: anEnablement [
	^ self new setEnablement: anEnablement
]

{ #category : 'accessing' }
GtLWorkbenchRootFormElement >> button [
	^ button
]

{ #category : 'accessing' }
GtLWorkbenchRootFormElement >> contentsTextOf: aFolder in: aChoice [
	| aText |
	aText := aChoice contentsTextOf: aFolder.
	aFolder = aChoice root ifFalse: [ ^ aText ].
	^ (self isSwitch
		ifTrue: [ 'the folder in use: ' ]
		ifFalse: [ 'the folder of this image: ' ]) , aText
]

{ #category : 'accessing' }
GtLWorkbenchRootFormElement >> editor [
	^ editor
]

{ #category : 'actions' }
GtLWorkbenchRootFormElement >> enableOrSwitch [
	button disable.
	resultLabel
		text: (self isSwitch
				ifTrue: [ 'Switching the workbench folder…' ]
				ifFalse: [ 'Enabling the workbench…' ]).
	enablement
		enableIn: self typedFolder
		inBackgroundThen: [ :aFailureOrNil | BlTaskAction enqueueElement: self action: [ self showEndedWith: aFailureOrNil ] ]
]

{ #category : 'updating' }
GtLWorkbenchRootFormElement >> gray: aString [
	^ aString asRopedText foreground: Color gray
]

{ #category : 'initialization' }
GtLWorkbenchRootFormElement >> initialize [
	super initialize.
	self
		hExact: 460;
		vFitContent;
		padding: (BlInsets all: 10);
		cellSpacing: 6.
	inUseLabel := self newGrayText: #'root-form-in-use'.
	editor := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude + BrGlamorousInputFieldSpacingAptitude;
			id: #'root-form-folder';
			hMatchParent;
			vFitContent;
			text: ''.
	editor editor
		when: BrTextEditorModifiedEvent
		do: [ :anEvent | self updateForTypedFolder ].
	contentsLabel := self newGrayText: #'root-form-contents'.
	noteEditor := BrEditor new
			aptitude: (BrGlamorousRegularEditorAptitude new
					glamorousRegularSmallSize;
					foreground: Color gray);
			id: #'root-form-note';
			beReadOnlyWithSelection;
			hMatchParent;
			vFitContent;
			text: ''.
	button := BrButton new
			aptitude: BrGlamorousButtonWithLabelAptitude;
			id: #'root-form-enable';
			label: 'Enable';
			action: [ self enableOrSwitch ].
	resultLabel := self newGrayText: #'root-form-result'.
	self
		addChildren: {BrLabel new
					aptitude: BrGlamorousLabelAptitude new bold;
					text: 'Workbench folder'.
				inUseLabel.
				editor.
				contentsLabel.
				noteEditor.
				button.
				resultLabel}
]

{ #category : 'accessing' }
GtLWorkbenchRootFormElement >> isSwitch [
	^ enablement isEnabled
]

{ #category : 'testing' }
GtLWorkbenchRootFormElement >> mayApplyTo: aFolder in: aChoice [
	"GTL_WORKBENCH_ROOT decides the folder until the image starts without it; enabled, the folder in use needs no switch."

	aChoice environmentRoot ifNotNil: [ ^ false ].
	^ (self isSwitch and: [ aFolder = aChoice root ]) not
]

{ #category : 'initialization' }
GtLWorkbenchRootFormElement >> newGrayText: anId [
	"A read-only text that wraps, so a long folder or refusal is never clipped. Its color comes with its text (gray:, red:): a foreground of the aptitude would hide the red of a refusal."

	^ BrEditor new
		aptitude: BrGlamorousRegularEditorAptitude new;
		id: anId;
		beReadOnlyWithSelection;
		hMatchParent;
		vFitContent;
		text: ''
]

{ #category : 'accessing' }
GtLWorkbenchRootFormElement >> noteTextIn: aChoice [
	aChoice environmentRoot
		ifNotNil: [ ^ GtLWorkbenchRootChoice environmentVariableName
				, ' names the folder at this image start: start the image without it to choose another folder' ].
	self isSwitch
		ifFalse: [ ^ 'Enable starts the workbench on this folder, made when missing; the choice is saved with the image. A workbench already there is read as it is.' ].
	^ 'Switch disables the workbench on ' , aChoice root fullName
		, ' and enables it on this folder, whose work sessions are read as they are. It is refused while work sessions or operations of the current folder run. No files move: the current folder keeps its work sessions and their files and can be chosen again.'
]

{ #category : 'updating' }
GtLWorkbenchRootFormElement >> red: aString [
	^ aString asRopedText foreground: Color red
]

{ #category : 'initialization' }
GtLWorkbenchRootFormElement >> setEnablement: anEnablement [
	enablement := anEnablement.
	editor text: enablement rootChoice root fullName.
	self updateForTypedFolder
]

{ #category : 'updating' }
GtLWorkbenchRootFormElement >> showEndedWith: aFailureOrNil [
	resultLabel
		text: (aFailureOrNil
				ifNil: [ self gray: 'Enabled at ' , enablement rootChoice root fullName ]
				ifNotNil: [ :aFailure | self red: aFailure messageText asString ]).
	self updateForTypedFolder
]

{ #category : 'accessing' }
GtLWorkbenchRootFormElement >> shownTexts [
	"What the form says, by part, for examples."

	^ Dictionary new
		at: #inUse put: inUseLabel text asString;
		at: #contents put: contentsLabel text asString;
		at: #note put: noteEditor text asString;
		at: #button put: button label asString;
		at: #result put: resultLabel text asString;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchRootFormElement >> typedFolder [
	^ editor text asString trimBoth
]

{ #category : 'updating' }
GtLWorkbenchRootFormElement >> updateForTypedFolder [
	| aChoice aFolder aRefusal |
	aChoice := enablement rootChoice.
	inUseLabel
		text: (self
				gray: (self isSwitch ifTrue: [ 'In use: ' ] ifFalse: [ 'Folder: ' ])
						, enablement folderText).
	aRefusal := [ aFolder := aChoice directoryOf: self typedFolder.
		nil ]
			on: GtLWorkbenchRootRefused
			do: [ :anError | anError messageText asString ].
	contentsLabel
		text: (aRefusal
				ifNil: [ self gray: (self contentsTextOf: aFolder in: aChoice) ]
				ifNotNil: [ self red: aRefusal ]).
	noteEditor text: (self noteTextIn: aChoice).
	button
		label: (self isSwitch ifTrue: [ 'Switch' ] ifFalse: [ 'Enable' ]);
		enabled: (aRefusal isNil and: [ self mayApplyTo: aFolder in: aChoice ])
]
