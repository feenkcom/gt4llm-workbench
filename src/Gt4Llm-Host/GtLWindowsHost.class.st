"
I am Windows as a host, not built yet: every intent that needs a capability is refused, with its reason.

A caller that plans reads the refusal before a step runs ({{gtMethod:GtLHost>>#refusalFor:}}), so nothing fails half way. What is known of Windows is mine: its file system is not case sensitive, its absolute paths start with a drive or a network share ({{gtMethod:GtLWindowsHost>>#isAbsolutePath:}}), and my layout ({{gtClass:GtLWindowsLayout}}) names its release downloads and VM programs, so a refusal, a resource key and a path setting follow the real system.
"
Class {
	#name : 'GtLWindowsHost',
	#superclass : 'GtLUnbuiltHost',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'testing' }
GtLWindowsHost class >> runsOn: anOSPlatform [
	^ anOSPlatform isWindows
]

{ #category : 'accessing' }
GtLWindowsHost class >> systemName [
	^ 'Windows'
]

{ #category : 'paths' }
GtLWindowsHost >> isAbsolutePath: aString [
	"A drive and a separator (C:\ or C:/) or a network share (\\server\share). A path with a backslash or slash first but no drive is not: it names a folder of the drive the process starts on, and C:folder one of the folder it starts in."

	(aString beginsWith: '\\') ifTrue: [ ^ true ].
	^ aString size >= 3
		and: [ aString first isLetter
				and: [ (aString at: 2) = $: and: [ '\/' includes: (aString at: 3) ] ] ]
]

{ #category : 'testing' }
GtLWindowsHost >> isCaseSensitive [
	^ false
]

{ #category : 'services' }
GtLWindowsHost >> newLayout [
	^ GtLWindowsLayout new
]
