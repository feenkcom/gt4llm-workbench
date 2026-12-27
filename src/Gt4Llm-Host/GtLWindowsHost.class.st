"
I am Windows as a host, not built yet: every intent that needs a capability is refused, with its reason.

A caller that plans reads the refusal before a step runs ({{gtMethod:GtLHost>>#refusalFor:}}), so nothing fails half way. What is known of Windows is mine: its file system is not case sensitive, and my layout ({{gtClass:GtLWindowsLayout}}) names its release downloads and VM programs, so a refusal and a resource key name the real system.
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

{ #category : 'testing' }
GtLWindowsHost >> isCaseSensitive [
	^ false
]

{ #category : 'services' }
GtLWindowsHost >> newLayout [
	^ GtLWindowsLayout new
]
