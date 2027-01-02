"
I am the editor of a setting whose type offers a few choices, such as the Preferred run mode ({{gtClass:GtLRunModeSettingType}}): one toggle per choice, the current value active. A click sets the setting at once, as Set does for a text ({{gtMethod:GtLSettingEditorElement>>#showEndOf:}}); a change refused or failed shows its reason and the toggle of the value kept is active again.
"
Class {
	#name : 'GtLChoiceSettingEditorElement',
	#superclass : 'GtLSettingEditorElement',
	#instVars : [
		'choices',
		'suppressed'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLChoiceSettingEditorElement >> choices [
	"The toggles of the choices of my setting's type."

	^ choices
]

{ #category : 'actions' }
GtLChoiceSettingEditorElement >> choose: aChoice [
	| anOperation |
	anOperation := workbench change: setting to: aChoice asString.
	anOperation
		whenEnded: [ :anEnded | self enqueueTask: (BlTaskAction new action: [ self showCurrentValue ]) ].
	self showEndOf: anOperation
]

{ #category : 'initialization' }
GtLChoiceSettingEditorElement >> setSetting: aSetting workbench: aWorkbench [
	setting := aSetting.
	workbench := aWorkbench.
	suppressed := false.
	self
		hMatchParent;
		vFitContent.
	choices := GtLFormChoices
			toggleGroupOf: (aSetting type choices
					collect: [ :each | each -> (aSetting type labelOfChoice: each) ])
			id: ('setting-' , aSetting key) asSymbol
			onSelect: [ :aChoice | suppressed ifFalse: [ self choose: aChoice ] ].
	reasonLabel := BrEditor new
			aptitude: BrGlamorousRegularEditorAptitude new;
			beReadOnlyWithoutSelection;
			hMatchParent;
			vFitContent;
			id: ('refusal-' , aSetting key) asSymbol.
	self showCurrentValue.
	self showReason: (aWorkbench settingsFile refusedValueOf: aSetting key).
	self
		addChildren: {choices.
				reasonLabel}
]

{ #category : 'private' }
GtLChoiceSettingEditorElement >> showCurrentValue [
	suppressed := true.
	[ GtLFormChoices select: (setting valueTextIn: workbench settings) in: choices ]
		ensure: [ suppressed := false ]
]
