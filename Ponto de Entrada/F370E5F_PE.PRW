
#INCLUDE 'Protheus.ch'

/*
Ponto de entrada que ajusta a query da contabilização Off-Line para tratar tipos de documentos
não previstos inicialmente.

Alan Oliveira - 23/12/2025
CAOA

https://tdn.totvs.com/display/public/PROT/F370E5F+-+Ponto+de+Entrada+para+filtrar+registros+do+SE5+da+rotina+CTBAFIN

Originalmente:
('PA','RA','BA','VL','V2','AP','EP','PE','RF','IF','CP','TL','ES','TR','DB','OD','LJ','E2','TE','  ')
('PA','RA','BA','VL','V2','AP','EP','PE','RF','IF','CP','TL','ES','DB','OD','LJ','E2','  ')
*/
User FUNCTION F370E5F()
    LOCAL cQRY    := PARAMIXB
    LOCAL cSELECT := ""
    LOCAL cFROM   := ""
    LOCAL cWHERE  := ""
  
    cSELECT := SUBSTR(cQRY, 1, AT("FROM",cQRY)-1)
    cFROM   := SUBSTR(cQRY, AT("FROM",cQRY),AT("WHERE",cQRY)-1-LEN(cSELECT))
    cWHERE  := SUBSTR(cQRY, AT("WHERE",cQRY))

    If AT("AND SE5.E5_TIPODOC IN (",cWHERE) > 0
       cWHERE := StrTran(cWHERE,"AND SE5.E5_TIPODOC IN (","AND SE5.E5_TIPODOC IN ('VA',")
    Endif

    cQRY := cSELECT + cFROM + cWHERE 
    
RETURN cQry
