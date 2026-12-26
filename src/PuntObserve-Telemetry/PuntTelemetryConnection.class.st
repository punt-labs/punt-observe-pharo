"
PHARO-TEL-1, PHARO-TEL-2, PHARO-TEL-3, PHARO-TEL-4, PHARO-TEL-5: Private SQLite connection releases finalizer registration before deterministic close, preventing a later native double close. Object subclasses represent explicit service or value boundaries.

  PuntTelemetryConnection new class name
  >>> #PuntTelemetryConnection
"
Class {
	#name : 'PuntTelemetryConnection',
	#superclass : 'SQLite3Connection',
	#category : 'PuntObserve-Telemetry',
	#package : 'PuntObserve-Telemetry'
}

{ #category : 'public API - operating' }
PuntTelemetryConnection >> basicExecute: sql [
 "Steps to completion: incremental_vacuum answers a row for each page it frees. Reports a failed step only after the statement is freed: Pharo can lose a termination that arrives while an exception unwinds through cleanup."
 | statement code |
 statement := self prepare: sql.
 code := 100. "SQLITE_ROW"
 [ [ code = 100 ] whileTrue: [ code := library step: statement handle ] ] ensure: [ self discard: statement ].
 statement stepOk: code.
 ^ 0
]

{ #category : 'private' }
PuntTelemetryConnection >> discard: statement [
 "Frees a statement without raising. SQLite3PreparedStatement>>finalize repeats the step failure and then skips clearing the freed pointer; garbage collection would free it again and crash the VM."
 | handle |
 handle := statement handle.
 handle manualRelease.
 library apiFinalize: handle.
 handle beNull
]

{ #category : 'public API - operating' }
PuntTelemetryConnection >> execute: sql with: parameters [
 | statement |
 statement := self prepare: sql.
 ^ [ statement execute: parameters ] ifCurtailed: [ self discard: statement ]
]

{ #category : 'public API - open/close' }
PuntTelemetryConnection >> forceClose [
 | handle |
 handle := dbHandle.
 handle ifNil: [ ^ self ].
 handle manualRelease.
 [ super forceClose ] ensure: [ handle beNull ]
]
