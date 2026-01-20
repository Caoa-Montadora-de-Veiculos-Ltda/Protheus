#include "totvs.ch"

/*
=========================================================================================
! Programa  ! VXA010OK   !  Autor  :  Jose Reynaldo Boava Jr    !    Data : 12/12/2025  !
=========================================================================================
! Descrição !  Ponto de entrada para validar antes da gravação nas tabelas              ! 
!           !  a realizar as verificações no PE.                                        !
=========================================================================================
! Uso       !  SIGAEVEI - VEIXA010 (Veículo Modelo II)                                  !
=========================================================================================
*/


USER FUNCTION VXA010OK()

   Local _aArea		   := GetArea()
   Local _cAlias   	   := GetNextAlias()
   Local _cCodProd      := ''
   Local _cCHASSI 	   := VV1->VV1_CHASSI 
   Local _cMODVEI 		:= VV1->VV1_MODVEI 
   Local _cSEGMOD		   := VV1->VV1_SEGMOD 
   Local _cCHASSI1 		:= M->VV1_CHASSI 
   Local _cMODVEI1 		:= M->VV1_MODVEI 
   Local _cSEGMOD1		:= M->VV1_SEGMOD 
   Local _cCodProd2     := ''
   Local _cCHASSI2 	   := ''
   Local _cMODVEI2      := ''
   Local _cSEGMOD2      := ''
   Local _cNUMTRA2      := ''
   Local cQuery         := ''
   Local _cMsg          := ''
   Local _cMsg01        := ''
   Local _cMsg02        := ''
   Local _lRet          := .T.

   _cCodProd   := alltrim(_cMODVEI) + alltrim(_cSEGMOD)
   _cCHASSI 	:= alltrim(_cCHASSI)
   _cMODVEI    := alltrim(_cMODVEI)
   _cSEGMOD    := alltrim(_cSEGMOD)

   _cCodProd1  := alltrim(_cMODVEI1) + alltrim(_cSEGMOD1)
   _cCHASSI1 	:= alltrim(_cCHASSI1)
   _cMODVEI1   := alltrim(_cMODVEI1)
   _cSEGMOD1   := alltrim(_cSEGMOD1)

    // Montando a Query de consulta para verificar a existencia do Produto + Chassi no PV do SIGAVEI

   cQuery := " SELECT "
   cQuery += "    VRK_FILIAL, "
   cQuery += "    VRK_PEDIDO, "
   cQuery += "    VRK_MODVEI, "
   cQuery += "    VRK_SEGMOD, "
   cQuery += "    VRK_COREXT, "
   cQuery += "    VRK_NUMTRA, "
   cQuery += "    VRK_CHASSI "
   cQuery += " FROM "+RETSQLNAME('VRK')+"  VRK"
   cQuery += " WHERE "
   cQuery += "    VRK_FILIAL = '" + xFilial('VRK') + "' AND "
   cQuery += "    VRK_CHASSI = '" + _cCHASSI + "' AND "
   cQuery += "    VRK_NUMTRA = ' ' AND "
   cQuery += "    D_E_L_E_T_ = ' ' "
	cQuery += " ORDER BY VRK_FILIAL,VRK_PEDIDO "

	cQuery := ChangeQuery(cQuery)
	
	dbUseArea(.T., "TOPCONN", TCGenQry(,,cQuery), _cAlias , .T., .T.)

   While (_cAlias)->(!EOF())

      _cCodProd2  := ''
      _cCHASSI2   := ''
      _cMODVEI2   := ''
      _cSEGMOD2   := ''
      _cPEDIDO2   := ''
      _cNUMTRA2   := ''

      _cCodProd2  := alltrim((_cAlias)->VRK_MODVEI) + alltrim((_cAlias)->VRK_SEGMOD)
      _cCHASSI2   := alltrim((_cAlias)->VRK_CHASSI)
      _cMODVEI2   := alltrim((_cAlias)->VRK_MODVEI)
      _cSEGMOD2   := alltrim((_cAlias)->VRK_SEGMOD)
      _cPEDIDO2   := alltrim((_cAlias)->VRK_PEDIDO)
      _cNUMTRA2   := alltrim((_cAlias)->VRK_NUMTRA)

      If Empty(_cNUMTRA2) .And. !Empty(_cCHASSI2)
         
         If _cCodProd2 <> _cCodProd1
            _cMsg01  := 'Pedido: ' + _cPEDIDO2 + ' ' + CRLF + 'Veiculo: ' + _cCodProd2 + ' ' + CRLF + 'Chassi: ' + _cCHASSI2 + '   Vinculado.' + CRLF
            _cMsg02  := 'Entre em contato com o Depto. Comercial antes de alterar !!!' + CRLF + ' ' + CRLF + 'Caso altere o Produto fique atento ao novo Saldo.'
            _cMsg    :=  _cMsg01+_cMsg02
            FWAlertInfo(_cMsg,'Aviso')
            lRet := .F.
            Exit
         Endif

	   EndIf

      (_cAlias)->(Dbskip())

   Enddo

   (_cAlias)->(DbCloseArea())
   RestArea(_aArea)

RETURN _lRet
