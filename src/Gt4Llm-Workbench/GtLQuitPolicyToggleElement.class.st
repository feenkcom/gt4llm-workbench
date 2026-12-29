"
I am the checkbox of one setting of the quit policy in the workbench's Quit policy view ({{gtMethod:GtLWorkbench>>#gtQuitPolicyFor:}}): whether the work sessions stop when the workbench image quits.

A click changes the setting through {{gtMethod:GtLWorkbench>>#change:to:}}, an operation of the workbench, and never waits for it: while the change is pending I show that it applies, then its outcome, and the box follows the setting once the change ended ({{gtMethod:GtLQuitPolicyToggleElement>>#toggle:}}). A refused change (another change still runs, a workbench image that may not write) shows its reason, and the box goes back to the setting's value.
"
Class {
	#name : 'GtLQuitPolicyToggleElement',
	#superclass : 'GtLSettingEditorElement',
	#instVars : [
		'checkbox'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLQuitPolicyToggleElement >> checkbox [
	^ checkbox
]

{ #category : 'initialization' }
GtLQuitPolicyToggleElement >> setSetting: aSetting workbench: aWorkbench [
	setting := aSetting.
	workbench := aWorkbench.
	self
		hMatchParent;
		vFitContent.
	checkbox := BrCheckbox new
			aptitude: BrGlamorousCheckboxAptitude;
			id: aSetting key;
			checked: (aSetting valueIn: aWorkbench settings);
			whenCheckedDo: [ self toggle: true ];
			whenUncheckedDo: [ self toggle: false ].
	reasonLabel := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
			id: ('refusal-' , aSetting key) asSymbol.
	self
		addChildren: {checkbox.
				reasonLabel}.
	self showReason: nil
]

{ #category : 'updating' }
GtLQuitPolicyToggleElement >> showChecked [
	"The box says what the setting holds. Showing it is not a click."

	| aValue |
	aValue := setting valueIn: workbench settings.
	checkbox isChecked = aValue ifFalse: [ checkbox checked: aValue ]
]

{ #category : 'actions' }
GtLQuitPolicyToggleElement >> toggle: aBoolean [
	"A click that asks for the value the setting holds already (the box following the setting) changes nothing."

	| anOperation |
	(setting valueIn: workbench settings) = aBoolean ifTrue: [ ^ self ].
	anOperation := workbench change: setting to: (setting type textOf: aBoolean).
	self showEndOf: anOperation.
	anOperation isEndSettled ifTrue: [ ^ self showChecked ].
	anOperation
		whenEnded: [ :anEnded | self enqueueTask: (BlTaskAction new action: [ self showChecked ]) ]
]
