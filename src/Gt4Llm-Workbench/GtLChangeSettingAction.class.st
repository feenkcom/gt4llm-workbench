"
I am the step that changes one setting of the workbench in `settings.json`, from one JSON value to another.

My check is satisfied when the setting has my new value already, needed when it has my old value, and impossible when it has neither: another change came between. A `settings.json` that cannot be written leaves the setting unchanged and fails my step. The change is announced once my operation has ended, so the Settings view updates then, and a change of the Beacon log setting (writesBeaconLogs) applies to whole operations: the operation that turns the log off is logged to its end, the one that turns it on is not logged. My undo is the same action with the values swapped. {{gtClass:GtLChangeSettingPlanner}} adds me.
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
	^ {GtLActionParameter named: #setting kind: #string.
		GtLActionParameter named: #from kind: #json.
		GtLActionParameter named: #to kind: #json}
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
GtLChangeSettingAction >> checkIn: aContext [
	| aValue |
	self setting
		ifNil: [ ^ GtLCheckResult
				impossible: 'no setting named ' , (self at: #setting) printString ].
	aValue := self setting jsonValueIn: (self workbenchIn: aContext) settings.
	aValue = (self at: #to)
		ifTrue: [ ^ GtLCheckResult
				satisfied: (self at: #setting) , ' is ' , (GtLCanonicalJson lineOf: aValue) , ' already' ].
	aValue = (self at: #from)
		ifTrue: [ ^ GtLCheckResult
				needed: (self at: #setting) , ' is ' , (GtLCanonicalJson lineOf: aValue) ].
	^ GtLCheckResult
		impossible: (self at: #setting) , ' is ' , (GtLCanonicalJson lineOf: aValue) , ', not '
				, (GtLCanonicalJson lineOf: (self at: #from))
				, ': another change came between'
]

{ #category : 'accessing' }
GtLChangeSettingAction >> intent [
	^ 'writes settings.json with ' , (self at: #setting) , ' changed from '
		, (GtLCanonicalJson lineOf: (self at: #from)) , ' to '
		, (GtLCanonicalJson lineOf: (self at: #to))
]

{ #category : 'accessing' }
GtLChangeSettingAction >> label [
	^ 'Set '
		, (self setting
				ifNil: [ self at: #setting ]
				ifNotNil: [ :aSetting | aSetting label ]) , ' to '
		, (GtLCanonicalJson lineOf: (self at: #to))
]

{ #category : 'running' }
GtLChangeSettingAction >> performIn: aContext [
	"A settings.json that cannot be written leaves the setting as it was, and fails my step with the reason. The change is announced when my operation has ended, so a setting that changes what is logged (writesBeaconLogs) applies to whole operations: the one that turns the Beacon log off is written with its end, the one that turns it on is not written."

	| aWorkbench |
	aWorkbench := self workbenchIn: aContext.
	self set: (self at: #to) in: aWorkbench.
	aWorkbench saveSettings
		ifNotNil: [ :aReason | 
			self set: (self at: #from) in: aWorkbench.
			^ aContext failWith: aReason ].
	aContext
		addEndAction: [ :anOperation | aWorkbench announcer announce: GtLWorkbenchSettingsChanged new ]
]

{ #category : 'running' }
GtLChangeSettingAction >> set: aJson in: aWorkbench [
	| aSetting |
	aSetting := self setting.
	aSetting value: (aSetting type valueOfJson: aJson) in: aWorkbench settings
]

{ #category : 'accessing' }
GtLChangeSettingAction >> setting [
	^ GtLWorkbenchSettings named: (self at: #setting) ifNone: [ nil ]
]

{ #category : 'running' }
GtLChangeSettingAction >> undoActionIn: aContext [
	^ self class
		setting: self setting
		from: (self at: #to)
		to: (self at: #from)
]
