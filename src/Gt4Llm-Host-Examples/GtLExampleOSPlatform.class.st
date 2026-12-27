"
I am an operating system that no host knows, for the examples of {{gtMethod:GtLHost class>>#forOSPlatform:}}.

I answer false to isMacOS, isUnix and isWindows and am named Plan 9, so the host of my system is a {{gtClass:GtLUnknownHost}}: it has no capability, its refusals name Plan 9, and it is never treated as POSIX ({{gtMethod:GtLHostExamples>>#unknownSystemIsNeverTreatedAsPosix}}).
"
Class {
	#name : 'GtLExampleOSPlatform',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Examples-Support',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Support'
}

{ #category : 'testing' }
GtLExampleOSPlatform >> isMacOS [
	^ false
]

{ #category : 'testing' }
GtLExampleOSPlatform >> isUnix [
	^ false
]

{ #category : 'testing' }
GtLExampleOSPlatform >> isWindows [
	^ false
]

{ #category : 'accessing' }
GtLExampleOSPlatform >> name [
	^ 'Plan 9'
]
