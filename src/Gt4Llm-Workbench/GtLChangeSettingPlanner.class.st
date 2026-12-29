"
I plan Change a setting: one setting of the workbench's `settings.json` takes the value of the text it was asked with.

My kind is {{gtMethod:GtLOperationKind class>>#changeSetting}}, an operation on the workbench target ({{gtMethod:GtLWorkbench>>#change:to:}}). One step, {{gtClass:GtLChangeSettingAction}}, from the value the setting has to the new one. I refuse an unknown setting, a text the setting refuses (with its reason), every change in a root another workbench version wrote ({{gtMethod:GtLWorkbench>>#rootProblem}}), and a settings file this workbench image may not write, such as one of a newer format ({{gtMethod:GtLChangeSettingPlanner>>#refusalOf:from:}}).
"
Class {
	#name : 'GtLChangeSettingPlanner',
	#superclass : 'GtLWorkbenchPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLChangeSettingPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	| aSetting aSettings |
	aSetting := self settingOf: aRequest.
	aSettings := (self workbenchOf: aFacts) settings.
	aPlan
		add: (GtLChangeSettingAction
				setting: aSetting
				from: (aSetting jsonValueIn: aSettings)
				to: (self newJsonOf: aRequest in: aSettings)).
	^ aPlan
]

{ #category : 'accessing' }
GtLChangeSettingPlanner >> kindKey [
	^ #changeSetting
]

{ #category : 'accessing' }
GtLChangeSettingPlanner >> label [
	^ 'Change a setting'
]

{ #category : 'accessing' }
GtLChangeSettingPlanner >> labelFor: aRequest [
	^ (self settingOf: aRequest)
		ifNil: [ self label ]
		ifNotNil: [ :aSetting | 'Change ' , aSetting label ]
]

{ #category : 'planning' }
GtLChangeSettingPlanner >> newJsonOf: aRequest in: aSettings [
	"The JSON value of the text of aRequest; signals when the setting refuses the text."

	| aSetting |
	aSetting := self settingOf: aRequest.
	^ aSetting type
		jsonOf: (aSetting valueFrom: (aRequest at: 'text') trimBoth in: aSettings)
]

{ #category : 'planning' }
GtLChangeSettingPlanner >> refusalOf: aRequest from: aFacts [
	"The texts of a refusal: an unknown setting, a root another workbench version wrote (GtLWorkbench>>#rootProblem), a settings file that must not be written, a text the setting refuses (its label and why)."

	| aSetting aWorkbench |
	(super refusalOf: aRequest from: aFacts) ifNotNil: [ :aReason | ^ aReason ].
	aSetting := (self settingOf: aRequest)
			ifNil: [ ^ 'no setting named ' , (aRequest at: 'setting') printString ].
	aWorkbench := self workbenchOf: aFacts.
	aWorkbench rootProblem ifNotNil: [ :aProblem | ^ aProblem ].
	aWorkbench settingsFile readProblem ifNotNil: [ :aProblem | ^ aProblem ].
	[ self newJsonOf: aRequest in: aWorkbench settings ]
		on: Error
		do: [ :anError | ^ aSetting label , ': ' , anError messageText ].
	^ nil
]

{ #category : 'accessing' }
GtLChangeSettingPlanner >> settingOf: aRequest [
	^ GtLWorkbenchSettings named: (aRequest at: 'setting') ifNone: [ nil ]
]
