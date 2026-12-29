"
I am the editor of a setup types setting in the workbench's Settings view: which setup types the New session form offers for one agent kind.

For Claude Code, a setup type is which Claude settings the workbench can write for a work session: None or Bedrock. I show one checkbox per setup type the agent kind knows; a click changes the setting at once ({{gtMethod:GtLWorkbench>>#change:to:}}). A type checked goes last, and the checked types are shown first in the setting's order, since the first one is the type of a new request. A refused change (the last type unchecked, a workbench image that may not write) shows the reason, and the boxes go back to the setting's value.
"
Class {
	#name : 'GtLSetupTypesEditorElement',
	#superclass : 'GtLSettingEditorElement',
	#instVars : [
		'checkboxes'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'actions' }
GtLSetupTypesEditorElement >> check: aName offered: aBoolean [
	"A type checked goes last, so the first offered one stays the type of a new request; a name the kind does not know stays. The boxes follow the setting once the change ended."

	| theOffered theNames anOperation |
	theOffered := setting valueIn: workbench settings.
	(theOffered includes: aName) = aBoolean ifTrue: [ ^ self ].
	theNames := aBoolean
			ifTrue: [ theOffered , {aName} ]
			ifFalse: [ theOffered copyWithout: aName ].
	anOperation := workbench change: setting to: (setting type textOf: theNames).
	self showEndOf: anOperation.
	anOperation isEndSettled
		ifTrue: [ self showChecked ]
		ifFalse: [ anOperation
				whenEnded: [ :anEnded | self enqueueTask: (BlTaskAction new action: [ self showChecked ]) ] ]
]

{ #category : 'initialization' }
GtLSetupTypesEditorElement >> newCheckboxFor: aName [
	^ BrCheckbox new
		aptitude: BrGlamorousCheckboxAptitude;
		id: ('setting-' , setting key , '-' , aName) asSymbol;
		whenCheckedDo: [ self check: aName offered: true ];
		whenUncheckedDo: [ self check: aName offered: false ]
]

{ #category : 'initialization' }
GtLSetupTypesEditorElement >> setSetting: aSetting workbench: aWorkbench [
	setting := aSetting.
	workbench := aWorkbench.
	self
		hMatchParent;
		vFitContent;
		cellSpacing: 2.
	checkboxes := aSetting agentKindClass setupTypeClasses
			collect: [ :each | each new formChoice -> (self newCheckboxFor: each new formChoice) ].
	reasonLabel := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
			id: ('refusal-' , aSetting key) asSymbol.
	self
		addChildren: (aSetting agentKindClass setupTypeClasses
				with: checkboxes
				collect: [ :aClass :aPair | 
					BrHorizontalPane new
						hMatchParent;
						vFitContent;
						alignCenterLeft;
						cellSpacing: 6;
						addChildren: {aPair value.
								BrLabel new
									aptitude: (BrGlamorousLabelAptitude new fontSize: 12);
									text: aClass formLabel , ' (' , aPair key , ')'} ]).
	self addChild: reasonLabel.
	self showChecked.
	self showReason: (aWorkbench settingsFile refusedValueOf: aSetting key)
]

{ #category : 'updating' }
GtLSetupTypesEditorElement >> showChecked [
	"The boxes say what the setting holds, in its order: the checked ones first, as offered, so the first checked is the choice of a new work session. Showing them is not a click."

	| theOffered theRows |
	theOffered := setting valueIn: workbench settings.
	checkboxes
		do: [ :aPair | 
			aPair value isChecked = (theOffered includes: aPair key)
				ifFalse: [ aPair value checked: (theOffered includes: aPair key) ] ].
	theRows := ((checkboxes select: [ :aPair | theOffered includes: aPair key ])
			sorted: [ :a :b | (theOffered indexOf: a key) <= (theOffered indexOf: b key) ])
			, (checkboxes reject: [ :aPair | theOffered includes: aPair key ])
			collect: [ :aPair | aPair value parent ].
	(self children asArray first: theRows size) = theRows asArray
		ifTrue: [ ^ self ].
	theRows do: [ :each | self removeChild: each ].
	theRows reverseDo: [ :each | self addChild: each at: 1 ]
]
