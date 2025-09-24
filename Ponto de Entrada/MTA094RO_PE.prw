#INCLUDE 'TOTVS.CH'
#INCLUDE 'PROTHEUS.CH'
#INCLUDE 'FWMVCDEF.CH'

#define CRLF chr(13) + chr(10)

/*---------------------------------------------------------------------------------------
{Protheus.doc} MTA094RO
O Ponto de Entrada MTA094RO, localizado na rotina de Liberação de Documento, permite adicionar opções no item Outras Ações.
@class    	Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib    	Nao Informado
@protected  Nao Informado
@author     DAC Denilso  
@single		02/07/2025
@version    Nao Informado
@since      Nao Informado  
@return    	Logico
@sample     Nao Informado
@obs        
@project    CAOA - GAP420  Alçada de emissao de nf no Protheu
@menu       Nao Informado
@history    
@See        https://tdn.totvs.com/display/public/PROT/TTLFI2_COM_DT_Ponto_de_Entrada_MTA094RO
--------------------------------------------------------------------------------------*/

Function U_MTA094RO()
Local _aRotina 		:= PARAMIXB[1]									As ARRAY
Local _nPos 														As NUMERIC	
//Local _nCount														As NUMERIC

	For _nPos := 1 To Len(_aRotina)
		If _nPos == 3 .Or. _nPos == 5 .Or. _nPos == 6		//3-rejeitar / 5 bloquear /6-Estornar
			Loop
		Endif 
		If _aRotina[_nPos,1] == "VIsualizar"
			_aRotina[_nPos,2] := Aclone(U_ZFcarregaArray(_aRotina[_nPos,2])) 
		Endif	
	Next	 	
//    Aadd(_aRotina,{"Aprovadores", "U_ZGENALCA('SCR', SCR->(Recno()), 2 /*nOpcx*/, '',  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)", 0, 2, 0, NIL})

    Aadd(_aRotina,{"Rejeitar Sol. Remessa Veic.", "U_ZMTA094R(SCR->CR_TIPO)", 0, 2, 0, NIL})

 	SetKey (VK_F2,{||U_ZGENALCA('SCR', SCR->(Recno()), 2 /*nOpcx*/, '',  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)})  //Aprovadores
 	SetKey (VK_F3,{||U_ZMTA094D()})		//Visualizar Documento

Return (_aRotina)


//Acrescentar itens em sub menu
Function U_ZFcarregaArray(_aSubMenu)
Local _aRet := {} 
Local _nPos 
Local _aVar := _aSubMenu[Len(_aSubMenu)]  //Guardo o ultimo registro do menu

	For _nPos := 1 To Len(_aSubMenu)
		Aadd(_aRet, _aSubMenu[_nPos])
	Next
	Aadd(_aRet, Aclone(_aVar))
	_nPos := Len(_aRet)
	_aRet[_nPos,1]	:= "Docto Remessa"
	_aRet[_nPos,2]	:= "U_ZMTA094D()"
	Aadd(_aRet, Aclone(_aVar))
	_nPos := Len(_aRet)
	_aRet[_nPos,1]	:= "Aprovadores"
	_aRet[_nPos,2]	:= "U_ZGENALCA('SCR', SCR->(Recno()), 2 /*nOpcx*/, '',  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)"
Return _aRet



/*/{Protheus.doc} _cTpdocPar
Função que rejeita documentos - Tipos ZR. 
@type function
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		Chamada pelo PE MTA094RO
			Credito Jedielson Rodrigues
/*/
Function U_ZMTA094R( _cTipodoc )
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cDoc      	:= SCR->CR_NUM											As CHARACTER
Local _cStatus   	:= SCR->CR_STATUS										As CHARACTER		
Local _cTpdocPar   	:= SuperGetMv("CAOA_NFR09", .F., "ZR")					As CHARACTER
Local _cMotivoRej   := " "													As CHARACTER
Local _cNumDoc		:= ""													As CHARACTER	
Local _cMens		:= ""													As CHARACTER	
Local _cUser 		:= RetCodUsr()											As CHARACTER	
Local _lRet 		:= .F.													As LOGICAL
Local _aMsg 		:= {}													As ARRAY
Local _nPos 																As NUMERIC

Begin Sequence
	If _cStatus == "01"
    	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+" esta Bloqueado (aguardando outros niveis)." )
		Break 
	Elseif _cStatus == "03"
     	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+" ja esta Liberado pelo usuario." )
		Break 
	Elseif _cStatus == "04"
     	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+" esta Bloqueado pelo usuario." )
		Break
	Elseif _cStatus $ "05|06|07"
    	Aadd(_aMsg, "Esse documento "+AllTrim(_cDoc)+"  esta Aprovado/rejeitado pelo nível." )
		Break
	Endif
	If _cTipodoc $ _cTpdocPar
    	_cMotivoRej := ZFMotRej( _cTipodoc )
    	If Empty(_cMotivoRej)
        	Break
    	Endif
	Endif	
    Begin Transaction
		_lRet := .T.
		_cNumDoc	:= AllTrim(SCR->CR_NUM)
        If RecLock("SCR",.F.)
            SCR->CR_DATALIB := dDataBase
            SCR->CR_USERLIB := SCR->CR_USER
            SCR->CR_LIBAPRO := SCR->CR_APROV
            SCR->CR_STATUS  := "06"
			SCR->CR_OBS     := _cMotivoRej
            SCR->(MsUnlock())
			If _cTipodoc $ "ZR"
				If !U_ZFTSTZZR(FwXFilial("SCR"), SCR->CR_NUM, "3", SCR->CR_USERLIB, SCR->CR_APROV, _cMotivoRej)  //ZFAT031
					Aadd(_aMsg, "Não foi possivel atualizer base !")
					_lRet := .F.
				Endif 
			Endif 
            //- Realiza rejeição das alçadas que ainda não foram aprovadas.
            If _lRet
				BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
					SELECT 	ISNULL( SCR.R_E_C_N_O_, 0)  AS  NREGSCR
					FROM  	%Table:SCR% SCR
					WHERE 	SCR.%notDel% 
						AND SCR.CR_FILIAL 	= %xFilial:SCR%
						AND SCR.CR_NUM		= %Exp:_cNumDoc%
						AND SCR.CR_TIPO		IN (%Exp:_cTipodoc%)	
						AND SCR.CR_STATUS	IN ('01','02','04')
				EndSql

                While (_cAliasPesq)->(!EOF()) .And. _lRet
                    SCR->(MsGoto((_cAliasPesq)->NREGSCR))
                    If SCR->(RecLock("SCR",.F.))
                        SCR->CR_DATALIB := dDataBase
                        SCR->CR_STATUS := "05"
                        SCR->(MsUnlock()) 
                    Else
						Aadd(_aMsg, "Não foi possivel atualizer arquivos de alçada !")
                        _lRet := .F.
                    EndIf
                    (_cAliasPesq)->(DbSkip())
                EndDo
			Endif 
			SCR->(MsUnlock())
		Endif 	
        If ! _lRet //- Valida Transação
            DisarmTransaction()
			Aadd(_aMsg, "Não foi possível rejeitar o Documento." )
		Endif
    End Transaction
End Sequence
If _lRet	
	_cMens := "Documento "+AllTrim(_cNumDoc)+" rejeitado com Sucesso  !"
Else 
	//MOSTRAR MSGENS CON ERRO
	If Len(_aMsg) > 0
		_cMens := ""
		For _nPos := 1 To Len(_aMsg)
			_cMens += _aMsg[_nPos] + CRLF
		Next
	Else 
		_cMens := "Problemas na Rotina U_ZMTA094R"	
	Endif 	
Endif 
ZZR->(dbSetOrder(1))
If ZZR->(DbSeek(FwXFilial("ZZR")+_cNumDoc))   
    Reclock("ZZR",.F.) 
    ZZR->ZZR_OBSMOV     := "Data "+DtoC(Date())+SubsTr(Time(),1,5)+CRLF+_cMens +CRLF+ AllTrim(ZZR->ZZR_OBSMOV) 
	If ZZR->(FieldPos("ZZR_USUALT")) > 0
		ZZR->ZZR_USUALT	:= _cUser
		ZZR->ZZR_DTALT 	:= Date()
		ZZR->ZZR_HSALT	:= SubsTr(Time(),1,5)
	Endif 	

    ZZR->(MsUnlock())                
Endif 	
FWAlertWarning(_cMens, "ATENCAO")
Return _lRet

/*/{Protheus.doc} ZFNumZZR
Tela para informar o motivo de Rejeição.@type function
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs		
/*/

Static Function ZFMotRej( _cTipodoc)
Local cMotivo := Space(150)                                 As CHARACTER
Local llBtOk  := .F.                                        As LOGICAL
Local oDlg	                                                As OBJECT
Local olMot	                                                As OBJECT
	
    DEFINE MSDIALOG oDlg FROM 150, 180 To 285, 700 TITLE "Motivo de Rejeição "PIXEL
    @ 010,007 Say "Motivo :" OF oDlg PIXEL
    @ 020,007 MSGET olMot VAR cMotivo PICTURE "@!" SIZE 250,11 	PIXEL

    DEFINE SBUTTON FROM 050, 200 TYPE 1 ENABLE ACTION {|| If(Empty(cMotivo), MsgStop("O campo 'Motivo' é obrigatório!"), oDlg:End()) } OF oDlg
    DEFINE SBUTTON FROM 050, 230 TYPE 2 ENABLE ACTION {|| llBtOk := FWAlertNoYes("Deseja cancelar a Rejeicao", "Atencao"),If(llBtOk == .T., oDlg:End(),) } OF oDlg
   
    Activate Dialog oDlg Centered
		
Return (cMotivo)



//Função responsável por mostrar dcumento gerado na Remessa
Function U_ZMTA094D()
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cNumDoc		:= AllTrim(SCR->CR_NUM)
Local _cTipodoc 	:= AllTrim(SCR->CR_TIPO)										As CHARACTER
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER

	If !_cTipodoc $ _cTpdocPar
		Return Nil
	Endif 
	
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	ISNULL( ZZR.R_E_C_N_O_, 0)  AS  NREGZZR
		FROM  	%Table:ZZR% ZZR
		WHERE 	ZZR.%notDel% 
			AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
			AND ZZR.ZZR_NUM		= %Exp:_cNumDoc%
	EndSql
	If (_cAliasPesq)->(EOF()) .Or. (_cAliasPesq)->NREGZZR == 0
		Return Nil 
	Endif 
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	ZZR->(FWExecView('Aprovação Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_VIEW ))
Return Nil





