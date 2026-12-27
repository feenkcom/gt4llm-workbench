"
I am the example launcher's own action that records its installation: installation.json in the installation folder names the release.

I stand for the action a consumer adds next to the shipped ones. My check is satisfied when the file names my release already. I need no undo: the undo of the unpack deletes the folder that holds my file. {{gtClass:GtLExampleLauncherPlanner}} plans me last.
"
Class {
	#name : 'GtLExampleRecordInstallationAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleRecordInstallationAction class >> folder: aLocation release: aString [
	^ self
		with: {#folder -> aLocation.
				#release -> aString} asDictionary
]

{ #category : 'declaring' }
GtLExampleRecordInstallationAction class >> jsonType [
	^ 'launcher.recordInstallation'
]

{ #category : 'declaring' }
GtLExampleRecordInstallationAction class >> parameters [
	^ {GtLParameter named: #folder kind: #location.
		GtLParameter named: #release kind: #string}
]

{ #category : 'running' }
GtLExampleRecordInstallationAction >> checkIn: aStep [
	^ ((aStep host readJson: (self recordFileIn: aStep))
		ifNil: [ nil ]
		ifNotNil: [ :aRecord | aRecord at: 'release' ifAbsent: [ nil ] ])
		= (self at: #release)
		ifTrue: [ GtLCheck satisfied: 'recorded already' ]
		ifFalse: [ GtLCheck needed: 'not recorded' ]
]

{ #category : 'accessing' }
GtLExampleRecordInstallationAction >> label [
	^ 'Record the installation ' , (self at: #folder) printString
]

{ #category : 'running' }
GtLExampleRecordInstallationAction >> performIn: aStep [
	aStep host
		writeJson: (OrderedDictionary new
				at: 'release' put: (self at: #release);
				yourself)
		to: (self recordFileIn: aStep)
]

{ #category : 'running' }
GtLExampleRecordInstallationAction >> recordFileIn: aStep [
	^ (aStep fileAt: (self at: #folder)) / 'installation.json'
]
