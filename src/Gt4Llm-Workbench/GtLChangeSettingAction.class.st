"
I am the step that changes one setting of the workbench in `settings.json`, from one JSON value to another.

My check is satisfied when the setting has my new value already, needed when it has my old value, and impossible when it has neither: another change came between. A `settings.json` that cannot be written leaves the setting unchanged and fails my step. The change is announced once my operation has ended, so the Settings view updates and a setting that changes what is logged applies to whole operations. My undo is the same action with the values swapped. {{gtClass:GtLChangeSettingPlanner}} adds me.
"
Class {
	#name : 'GtLChangeSettingAction',
	#superclass : 'GtLWorkbenchAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLChangeSettingAction class >> jsonType [
	^ 'workbench.changeSetting'
]

{ #category : 'declaring' }
GtLChangeSettingAction class >> parameters [
	^ {GtLParameter named: #setting kind: #string.
		GtLParameter named: #from kind: #json.
		GtLParameter named: #to kind: #json}
]

{ #category : 'instance creation' }
GtLChangeSettingAction class >> setting: aSetting from: anOldJson to: aNewJson [
	^ self
		with: (Dictionary new
				at: 'setting' put: aSetting key asString;
				at: 'from' put: anOldJson;
				at: 'to' put: aNewJson;
				yourself)
]

{ #category : 'running' }
GtLChangeSettingAction >> checkIn: aStep [
	| aValue |
	self setting
		ifNil: [ ^ GtLCheck impossible: 'no setting named ' , (self at: #setting) printString ].
	aValue := self setting jsonValueIn: (self workbenchIn: aStep) settings.
	aValue = (self at: #to)
		ifTrue: [ ^ GtLCheck
				satisfied: (self at: #setting) , ' is ' , (GtLJson write: aValue) , ' already' ].
	aValue = (self at: #from)
		ifTrue: [ ^ GtLCheck needed: (self at: #setting) , ' is ' , (GtLJson write: aValue) ].
	^ GtLCheck
		impossible: (self at: #setting) , ' is ' , (GtLJson write: aValue) , ', not '
				, (GtLJson write: (self at: #from)) , ': another change came between'
]

{ #category : 'running' }
GtLChangeSettingAction >> compensationIn: aStep [
	^ self class
		setting: self setting
		from: (self at: #to)
		to: (self at: #from)
]

{ #category : 'accessing' }
GtLChangeSettingAction >> intent [
	^ 'writes settings.json with ' , (self at: #setting) , ' changed from '
		, (GtLJson write: (self at: #from)) , ' to ' , (GtLJson write: (self at: #to))
]

{ #category : 'accessing' }
GtLChangeSettingAction >> label [
	^ 'Set '
		, (self setting
				ifNil: [ self at: #setting ]
				ifNotNil: [ :aSetting | aSetting label ]) , ' to '
		, (GtLJson write: (self at: #to))
]

{ #category : 'running' }
GtLChangeSettingAction >> performIn: aStep [
	"A settings.json that cannot be written leaves the setting as it was, and fails my step with the reason. The change is announced when my operation has ended, so a setting that changes what is logged (writesBeaconLogs) applies to whole operations: the one that turns the Beacon log off is written with its end, the one that turns it on is not written."

	| aWorkbench aSettings |
	aWorkbench := self workbenchIn: aStep.
	aSettings := aWorkbench settings.
	self set: (self at: #to) in: aSettings.
	aWorkbench saveSettings
		ifNotNil: [ :aReason | 
			self set: (self at: #from) in: aSettings.
			^ aStep failWith: aReason ].
	aStep
		addEndAction: [ :anOperation | aWorkbench announcer announce: GtLWorkbenchSettingsChanged new ]
]

{ #category : 'running' }
GtLChangeSettingAction >> set: aJson in: aSettings [
	| aSetting |
	aSetting := self setting.
	aSetting value: (aSetting type valueOfJson: aJson) in: aSettings.
	aSettings forgetRefusedValueOf: aSetting key
]

{ #category : 'accessing' }
GtLChangeSettingAction >> setting [
	^ GtLWorkbenchSettings named: (self at: #setting) ifNone: [ nil ]
]
