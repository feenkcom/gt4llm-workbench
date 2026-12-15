"
I export packages as the Tonel files a session image loads (GtLBootstrapExport), and keep each export in memory while the code is unchanged: the files of a set of packages are serialized once, and any code change of the image (a method, class, protocol, package or tag announcement of SystemAnnouncer) forgets them all. Examples fake me (GtLFakePackageExporter, GtLWorkbenchEnvironment>>packageExporter) where the export itself is not the subject.
"
Class {
	#name : 'GtLPackageExporter',
	#superclass : 'Object',
	#classVars : [
		'Exports'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'exporting' }
GtLPackageExporter class >> exports [
	"Package names -> {files. digest}, while the code is unchanged: any code change of the image forgets them all."

	^ Exports
		ifNil: [ self subscribeToCodeChanges.
			Exports := Dictionary new ]
]

{ #category : 'exporting' }
GtLPackageExporter class >> forgetExports [
	Exports := nil
]

{ #category : 'exporting' }
GtLPackageExporter class >> isExported: theNames [
	^ Exports notNil and: [ Exports includesKey: theNames asArray ]
]

{ #category : 'exporting' }
GtLPackageExporter class >> subscribeToCodeChanges [
	"Once: an export forgotten and made again does not subscribe a second time."

	(SystemAnnouncer uniqueInstance hasSubscriber: self) ifTrue: [ ^ self ].
	SystemAnnouncer uniqueInstance weak
		when: MethodAnnouncement , ClassAnnouncement , ProtocolAnnouncement
				, PackageAnnouncement , PackageTagAnnouncement
		send: #forgetExports
		to: self
]

{ #category : 'exporting' }
GtLPackageExporter >> digestOfFiles: theFiles [
	"The digest of the paths and contents, in the order of the paths: the name of the export's folder."

	^ GtLAtomicFile
		digestOf: (String
				streamContents: [ :aStream | 
					theFiles
						keysAndValuesDo: [ :aPath :aContents | 
							aStream
								nextPutAll: aPath;
								lf;
								nextPutAll: aContents ] ])
]

{ #category : 'exporting' }
GtLPackageExporter >> exportOf: thePackageNames [
	"{relative path -> contents. digest} of the Tonel export of the packages, from memory while their code is unchanged."

	^ self class exports
		at: thePackageNames asArray
		ifAbsentPut: [ | theFiles |
			theFiles := self filesOfPackagesNamed: thePackageNames.
			{theFiles.
				self digestOfFiles: theFiles} ]
]

{ #category : 'exporting' }
GtLPackageExporter >> filesOfPackagesNamed: thePackageNames [
	"Relative path -> contents of the Tonel files of the packages, written into a memory file system."

	| aDirectory |
	aDirectory := FileSystem memory / 'export'.
	aDirectory ensureCreateDirectory.
	thePackageNames
		do: [ :aName | 
			| aPackage |
			aPackage := MCPackage named: aName.
			TonelWriter
				fileOut: (MCVersion
						package: aPackage
						info: (MCVersionInfo
								name: aName , '-bootstrap'
								id: UUID new
								message: 'bootstrap'
								date: Date today
								time: Time now
								author: 'workbench'
								ancestors: #()
								stepChildren: #())
						snapshot: aPackage snapshot
						dependencies: #())
				on: aDirectory ].
	^ ((aDirectory allFiles
		collect: [ :each | (each relativeTo: aDirectory) fullName -> each contents ])
		asSortedCollection: [ :a :b | a key <= b key ]) asArray asOrderedDictionary
]
