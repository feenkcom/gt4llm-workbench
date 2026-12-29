"
I am a process that a host started or found, with its identity and a name.

I answer my pid and start time ({{gtClass:GtLProcessIdentity}}) and whether I am alive, which my host's processes service tells ({{gtMethod:GtLHostProcess>>#isAlive}}). A host answers me for {{gtMethod:GtLHost>>#spawn:}}, {{gtMethod:GtLHost>>#startLong:exitCodeFile:}} and {{gtMethod:GtLHost>>#processWithPid:}}, and kills me by my identity ({{gtMethod:GtLHost>>#kill:}}).
"
Class {
	#name : 'GtLHostProcess',
	#superclass : 'Object',
	#instVars : [
		'identity',
		'name',
		'host'
	],
	#category : 'Gt4Llm-Host-Processes',
	#package : 'Gt4Llm-Host',
	#tag : 'Processes'
}

{ #category : 'instance creation' }
GtLHostProcess class >> identity: anIdentity name: aString host: aHost [
	^ self new setIdentity: anIdentity name: aString host: aHost
]

{ #category : 'converting' }
GtLHostProcess >> asProcessIdentity [
	^ identity
]

{ #category : 'testing' }
GtLHostProcess >> isAlive [
	^ host processes isAlive: identity
]

{ #category : 'accessing' }
GtLHostProcess >> name [
	^ name
]

{ #category : 'accessing' }
GtLHostProcess >> pid [
	^ identity pid
]

{ #category : 'printing' }
GtLHostProcess >> printOn: aStream [
	aStream
		nextPutAll: 'pid ';
		print: self pid;
		space;
		nextPutAll: (name ifNil: [ '' ])
]

{ #category : 'initialization' }
GtLHostProcess >> setIdentity: anIdentity name: aString host: aHost [
	identity := anIdentity.
	name := aString.
	host := aHost
]

{ #category : 'accessing' }
GtLHostProcess >> startTime [
	^ identity startTime
]
