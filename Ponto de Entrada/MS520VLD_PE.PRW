#Include 'Protheus.ch'
#Include "TOTVS.CH"

/*
{Protheus.doc} MS520VLD
Validar ou não a exclusão da nota:.

@author  Sandro Gonçalves Ferreira
@version 1.0
@since   07/06/2022
@return  Nil  Sem retorno.
@Obs      11/08/2024 - DAC - Denilso  
          GAP420 - Atualizado para validar processo de Controle Envio de Remessa       
@history  24/11/2026 - Joni - Chamado 001000: recusa o cancelamento quando a MEMO (PVM) do pedido de veiculo
          da nota tem baixa (fPVMBaixa); a MEMO sem baixa e cancelada pelo MS520DEL (fCancPVM).
@sample
         MS520VLD()

Campos que serão comparados:
--------------------------------
F2_EMISSAO = DATA DE EMISSAO
F2_HORA    = HORA DE EMISSAO
--------------------------------
F2_DAUTNFE = DATA DA AUTORIZAÇÃO
F2_HAUTNFE = HORA DA AUTORIZAÇÃO
--------------------------------
CMV_FAT008 = Parametro se indica se processa a rotina ou não .T. = Valida a Exclusão ou .F. = Não Valida a Exclusão

*/

User Function MS520VLD()
//Local cProcessa  := GetMV("CMV_FAT008",,.T.)                As Character
//Local cRet       := .F.
//Local dDtLim     := (GetMV("MV_SPEDEXC",,.T.)/24)           As Numeric   //DaySum(SF2->F2_DAUTNFE, 1)'
//Local hHrAtu        := Time()                                    As Character          
//Local dDtAtu        := Date()                                    As Date

Local _lProcessa    := GetMV("CMV_FAT008",,.T.)                  As Logical
Local _lRet         := .T.                                       As Logical
Local _nDtLim       := (GetMV("MV_SPEDEXC",,.T.)/24)             As Numeric   //DaySum(SF2->F2_DAUTNFE, 1)'
Local _cHrAtu       := Time()                                    As Character          
Local _cMens        := ""                                        As Character
Local _dDtAtu       := Date()                                    As Date
Local _dDtLim       := Date()                                    As Date
Local _lSE1Baixa    := .F.                                       As Logical
Local _cTitPVM      := ""                                        As Character

Begin Sequence 
     If ! _lProcessa
          Break 
     Endif      
     
     if !fSe1Baixa()
          _cMens := "Documento já possui Baixa no Financeiro, não é permitido seguir com o cancelamento !" +CHR(13)+CHR(10)
          _cMens += "Estornar a baixa no Protheus e/ou no SAP antes de cancelar o documento."
          //Aviso("Atenção","Documento já possui Baixa, não é permitido seguir com o cancelamento!",{"Ok"})
          FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
          _lRet := .F.
          _lSE1Baixa := .T.
          Break
     Endif
     //Chamado 001000 - a MEMO (PVM) do pedido de veiculo sera cancelada junto (MS520DEL/fCancPVM):
     //com baixa nao da para cancelar, mesma regra dos titulos da propria NF
     if !fPVMBaixa(@_cTitPVM)
          _cMens := "A MEMO (PVM) do pedido de veículo desta nota já possui Baixa no Financeiro (" + _cTitPVM + "), não é permitido seguir com o cancelamento !" +CHR(13)+CHR(10)
          _cMens += "Estornar a baixa da MEMO antes de cancelar o documento."
          FWAlertWarning(_cMens, "ATENCAO")
          _lRet := .F.
          _lSE1Baixa := .T.
          Break
     Endif
     //   Se ainda não foi transmitida(ou não autorizada), pode cancelar
     if SF2->F2_FIMP $ 'N' .Or. EMPTY(SF2->F2_DAUTNFE)  
          //dDtLim := (dDtLim+dDtAtu)
          _dDtLim := ( _dDtAtu +_nDtLim )
          Break 
     Else
          //dDtLim := (dDtLim+SF2->F2_DAUTNFE)
          _dDtLim := ( SF2->F2_DAUTNFE + _nDtLim)
     Endif
     //   Até dia anterior do prazo pode cancelar sem precisar ver o horário
     //if ( dDtAtu < dDtLim  .and. SF2->F2_DAUTNFE < dDtLim )  
     if ( _dDtAtu < _dDtLim  .and. SF2->F2_DAUTNFE < _dDtLim )  
          Break 
     Endif
     // No dia do prazo pode cancelar até o horário permitido
     if ( _dDtLim == _dDtAtu ) .and. (  _cHrAtu  <= SF2->F2_HAUTNFE )
          Break 
     Endif
     _lRet := .F. 
End  Sequence  

if !_lSE1Baixa
     If !_lRet
          _cMens := "Documento passa do Prazo de 24 Horas da autorização, não é permitido seguir com o cancelamento !"
          //Aviso("Atenção","Documento passa do Prazo de 24 Horas da autorização, não é permitido seguir com o cancelamento!",{"Ok"})
          FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
     Else 
          //Valida se existe Solicitação de Remessa com Nota e se possui nota de Entrega
          If ExisteSX2("ZZR")
               _lRet := MS520VLDSR()
          Endif           

	     //Verifica se existem títulos desta NF em borderô - ID 000567
	     If _lRet .AND. FindFunction("U_F0156701")   
	          _lRet := U_F0156701()
	     Endif      
     Endif
EndIf

Return _lRet



//Valida se existe Solicitação de Remessa com Nota e se possui nota de Entrega
Static Function MS520VLDSR() 
Local _lRet         := .T.
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER
Local _cMsg													As CHARACTER

Begin Sequence
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT ISNULL( ZZR.R_E_C_N_O_, 0) 		AS  NREGZZR
        FROM %Table:ZZR% ZZR
       	WHERE ZZR.%NotDel% 
            AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
            AND ZZR.ZZR_CODCLI 	= %Exp:SF2->F2_CLIENTE% 
            AND ZZR.ZZR_LOJCLI 	= %Exp:SF2->F2_LOJA% 
            AND ZZR.ZZR_NFSREM 	= %Exp:SF2->F2_DOC% 
            AND ZZR.ZZR_NFSSER 	= %Exp:SF2->F2_SERIE% 
	EndSql

	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGZZR == 0
		Break
	EndIf	
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	//("ZZR->ZZR_STATUS=='5'","Devolucao Realizada")
	//("ZZR->ZZR_STATUS=='7'","Rejeitado")
	//("ZZR->ZZR_STATUS=='8'","Cancelado")
     If !Empty(ZZR->ZZR_NFERET) .And. !ZZR->ZZR_STATUS $ "5_7_8"
          _cMsg := "Existe Nota Fiscal de Entrada "+ZZR->ZZR_NFESER+"-"+ZZR->ZZR_NFERET+" relacionada a Solicitação de Remessa !"
	     FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
          _lRet := .F.
     Endif 
End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet 



Static Function fSe1Baixa()
Local _lRet         := .T.
Local _cAliasSE1  	:= GetNextAlias()		

BeginSql Alias _cAliasSE1

SELECT COUNT(E1.E1_NUM) AS TOTAL 
FROM  %table:SE1% E1
WHERE   E1.E1_FILORIG = %Exp:SF2->F2_FILIAL%
    AND E1.E1_NUM     = %Exp:SF2->F2_DOC% 
    AND E1.E1_PREFIXO = %Exp:SF2->F2_SERIE%
    AND E1.E1_CLIENTE = %Exp:SF2->F2_CLIENTE% 
    AND E1.E1_LOJA    = %Exp:SF2->F2_LOJA%
    AND E1.E1_BAIXA   <> ' '
    AND E1.%NotDel%
EndSql

if !(_cAliasSE1)->(Eof()) .AND. (_cAliasSE1)->TOTAL == 0
     _lRet := .T.
else
     _lRet := .F.
endif

If Select((_cAliasSE1)) <> 0
	(_cAliasSE1)->(DbCloseArea())
	Ferase(_cAliasSE1+GetDBExtension())
Endif 

Return _lRet

/*/{Protheus.doc} fPVMBaixa
Chamado 001000 - Verifica se a MEMO (E1_PREFIXO = PVM) do pedido de veiculo dos itens desta
nota tem baixa (total ou parcial). Mesmo caminho que o MS520DEL usa para achar o item:
SD2 > SDB (chassi) > SC6 (C6_PEDCLI) > VRJ (VRJ_PEDCOM) > VRK (chassi) > VRL (PVM) > SE1.
@type   Static Function
@author Joni
@since  24/11/2026
@param  cTitPVM, Character, (referencia) titulos com baixa, para a mensagem
@return Logical, .T. = nenhuma MEMO com baixa (pode cancelar) / .F. = existe MEMO com baixa
/*/
Static Function fPVMBaixa(cTitPVM)
Local _lRet       := .T.
Local _cAliasPVM  := GetNextAlias()
Local _cFilSDB    := xFilial("SDB")
Local _cFilSC6    := xFilial("SC6")
Local _cFilVRJ    := xFilial("VRJ")
Local _cFilVRK    := xFilial("VRK")
Local _cFilVRL    := xFilial("VRL")
Local _cFilSE1    := xFilial("SE1")

cTitPVM := ""

BeginSql Alias _cAliasPVM
     SELECT DISTINCT SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA
       FROM %table:SD2% SD2
      INNER JOIN %table:SDB% SDB
         ON SDB.DB_FILIAL  = %Exp:_cFilSDB%
        AND SDB.DB_PRODUTO = SD2.D2_COD
        AND SDB.DB_LOCAL   = SD2.D2_LOCAL
        AND SDB.DB_NUMSEQ  = SD2.D2_NUMSEQ
        AND SDB.DB_NUMSERI <> ' '
        AND SDB.%NotDel%
      INNER JOIN %table:SC6% SC6
         ON SC6.C6_FILIAL  = %Exp:_cFilSC6%
        AND SC6.C6_NUM     = SD2.D2_PEDIDO
        AND SC6.C6_ITEM    = SD2.D2_ITEMPV
        AND SC6.C6_PEDCLI  <> ' '
        AND SC6.%NotDel%
      INNER JOIN %table:VRJ% VRJ
         ON VRJ.VRJ_FILIAL = %Exp:_cFilVRJ%
        AND VRJ.VRJ_PEDCOM = SC6.C6_PEDCLI
        AND VRJ.%NotDel%
      INNER JOIN %table:VRK% VRK
         ON VRK.VRK_FILIAL = %Exp:_cFilVRK%
        AND VRK.VRK_PEDIDO = VRJ.VRJ_PEDIDO
        AND VRK.VRK_CHASSI = SDB.DB_NUMSERI
        AND VRK.%NotDel%
      INNER JOIN %table:VRL% VRL
         ON VRL.VRL_FILIAL = %Exp:_cFilVRL%
        AND VRL.VRL_PEDIDO = VRK.VRK_PEDIDO
        AND VRL.VRL_ITEPED = VRK.VRK_ITEPED
        AND VRL.VRL_E1PREF = 'PVM'
        AND VRL.VRL_CANCEL = '0'
        AND VRL.%NotDel%
      INNER JOIN %table:SE1% SE1
         ON SE1.E1_FILIAL  = %Exp:_cFilSE1%
        AND SE1.E1_PREFIXO = VRL.VRL_E1PREF
        AND SE1.E1_NUM     = VRL.VRL_E1NUM
        AND SE1.E1_PARCELA = VRL.VRL_E1PARC
        AND SE1.E1_CLIENTE = VRL.VRL_E1CLIE
        AND SE1.E1_LOJA    = VRL.VRL_E1LOJA
        AND ( SE1.E1_BAIXA <> ' ' OR SE1.E1_SALDO <> SE1.E1_VALOR )
        AND SE1.%NotDel%
      WHERE SD2.D2_FILIAL  = %Exp:SF2->F2_FILIAL%
        AND SD2.D2_DOC     = %Exp:SF2->F2_DOC%
        AND SD2.D2_SERIE   = %Exp:SF2->F2_SERIE%
        AND SD2.D2_CLIENTE = %Exp:SF2->F2_CLIENTE%
        AND SD2.D2_LOJA    = %Exp:SF2->F2_LOJA%
        AND SD2.%NotDel%
EndSql

While (_cAliasPVM)->(!Eof())
     _lRet   := .F.
     cTitPVM += IIf(Empty(cTitPVM), "", ", ") + AllTrim((_cAliasPVM)->E1_PREFIXO) + "/" + AllTrim((_cAliasPVM)->E1_NUM) + "/" + AllTrim((_cAliasPVM)->E1_PARCELA)
     (_cAliasPVM)->(DbSkip())
EndDo

(_cAliasPVM)->(DbCloseArea())

Return _lRet
