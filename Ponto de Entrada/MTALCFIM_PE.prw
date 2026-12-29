#INCLUDE 'TOTVS.CH'
#INCLUDE 'PROTHEUS.CH'

#define CRLF chr(13) + chr(10)

/*/{Protheus.doc} MTALCFIM
Ponto de Entrada MTALCFIM no final da função MaAlcDoc - Controla a alçada dos documentos.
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
@project    CAOA - GAP420  Alçada de emissao de nf no Protheus
@menu       Nao Informado
@history
@See        https://tdn.totvs.com/display/public/PROT/MTALCFIM
/*/
User Function MTALCFIM()

    Local _aDocto       := ParamIXB[1]                                          As ARRAY
    Local _dDataRef     := ParamIXB[2]                                          As Date
    Local _nOper        := ParamIXB[3]                                          As NUMERIC
    Local _lResiduo     := ParamIXB[5]                                          As LOGICAL
    Local _lRet         := .T.                                                  As LOGICAL

    Local _cDocSF1      := ParamIXB[4]                                          As CHARACTER
    Local _cTipoSCR     := ""                                                   As CHARACTER
    Local _cDoc         := ""                                                   As CHARACTER
    Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER
    Local _cGrupoApv   	:= AllTrim(SuperGetMv("CAOA_NFR10", .F., ""))		    As CHARACTER
    Local _cMens

    Begin Sequence
        //Tem que vir informado dcto
        If ValType(_aDocto) <> "A"
            //_lRet   := .F.
            _lRet := Nil    //Colocar NIL no retorno para na função MATXALC na execução do PE seja mantido a alçada Padrão, e não deixar o PC como liberado
            _cMens  := "Inconsistencia encontrada, não esta verificando documento, comunique o Administrador de Sistemas"
            FWAlertWarning(_cMens, "MTALCFIM")
            Break
        Endif
        _cDoc := AllTrim(_aDocto[1])
        //Garantir que esteja pegando o dado corretamente
        If Len(_aDocto) > 1
            _cTipoSCR := _aDocto[2]
        Endif
        //Somente realizar este processo se for para Remessa
        If !Empty(_cTipoSCR) .And. !_cTipoSCR $ _cTpdocPar
            _lRet := Nil    //Colocar NIL no retorno para na função MATXALC na execução do PE seja mantido a alçada Padrão, e não deixar o PC como liberado
            Break
        Endif
        _lRet := U_ZMTALCFIM(_nOper, _cTipoSCR, _aDocto, _cDocSF1, _dDataRef, _lResiduo)
        If _nOper == 5   //Caso seja estorno criar novo processo
            ZZR->(dbSetOrder(1))
            If !ZZR->(DbSeek(FwXFilial("ZZR")+_cDoc))
                _cMens := "Não Localizado Remessa de Veiculo numero "+ _cDoc +" ! "
                FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
                Break
            Endif
            If U_ZGENSCR(ZZR->ZZR_NUM, _cTpdocPar, _cGrupoApv, ZZR->ZZR_OBS)
                _cMens := "Gerado novo processo de Aprovacao "+DtoC(Date)+" "+SubsTr(Time(),1,5) +" devido a estorno ! "
            Else
                _cMens := "Não foi possivel gerar processo de Aprovacao "+DtoC(Date)+" "+SubsTr(Time(),1,5) +" devido a estorno ! "
            Endif
            //Gravar OBSMOV
            U_ZFT31GRVO( _cMens)   //ZFAT31B
            FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
        Endif
    End Sequence

    //Id 385 - Identificar inclusão de documento PC quando IP totalmente aprovado
    //Necessário que o retorno nulo para respeitar a variável lRetorno da função MaAlcDoc e manter C7_CONAPRO = "L"
    If FwIsInCallStack("A097ProcLib") .And. FwIsInCallStack("MaAlcDoc") .And. _nOper == 1 .And. _aDocto[2] == "PC"
        _lRet := Nil
    EndIf

    If FindFunction("U_F0116705") .And. FwIsInCallStack("A120GRAVA")
        _lRet := U_F0116705(_aDocto)
    EndIf

    //Id 682 - Atualizações no final da alçada
    If FindFunction("U_F0168201") .And. (FwIsInCallStack("CN121ALCMD") .Or. FwIsInCallStack("A110GRAVA"))
        _lRet := U_F0168201(_aDocto, _nOper)
    EndIf

Return  _lRet

/*/{Protheus.doc} ZMTALCFIM
Função responsavel atualizar status do SCR e ZZR
@type function
@author 	DAC- Denilso
@since 		14/07/2025
@version 	1.0

			// Definição da legenda
			aAdd(aLegenda, { "CR_STATUS=='01'", "BR_AZUL" , STR0001 }) //"Blqueado (aguardando outros niveis)"
			aAdd(aLegenda, { "CR_STATUS=='02'", "DISABLE" , STR0002 }) //"Aguardando Liberacao do usuario"
			aAdd(aLegenda, { "CR_STATUS=='03'", "ENABLE"  , STR0003 }) //"Documento Liberado pelo usuario"
			aAdd(aLegenda, { "CR_STATUS=='04'", "BR_PRETO", STR0004 }) //"Documento Bloqueado pelo usuario"
			aAdd(aLegenda, { "CR_STATUS=='05'", "BR_CINZA", STR0005 }) //"Documento Liberado por outro usuario"
			aAdd(aLegenda, { "CR_STATUS=='06'", "BR_CANCEL",STR0025 }) //"Documento Rejeitado pelo usuário"
			aAdd(aLegenda, { "CR_STATUS=='07'","BR_AMARELO", STR0057 }) //"Documento Rejeitado ou Bloqueado por outro usuário"
/*/
Function U_ZMTALCFIM(_nOper, _cTipoSCR, _aDocto, _cDocSF1, _dDataRef, _lResiduo)
Local _aAreaSCR     := SCR->(FwGetArea())                               As ARRAY
Local _aAreaZZR     := ZZR->(FwGetArea())                               As ARRAY
Local _aObs         := {}                                               As ARRAY
Local _aStatus      := {}                                               As ARRAY

Local _cDoc         := AllTrim(_aDocto[1])                              As LOGICAL
Local _lScr         := .F.                                              As LOGICAL
Local _lRet         := .F.                                              As LOGICAL
Local _lFirstNiv    := .T.                                              As LOGICAL
Local _lFirstNiv2   := .T.                                              As LOGICAL
Local _lPendente    := .F.                                              As LOGICAL
Local _lZZR         := .T.                                              As LOGICAL

Local _cAuxNivel    := " "                                              As CHARACTER
Local _cStatus      := ""                                               As CHARACTER
Local _cStatusZZR   := ""                                               As CHARACTER
Local _cDescStatus  := ""                                               As CHARACTER
Local _cMotivo      := ""                                               As CHARACTER
Local _nRegSCR      := 0                                                As NUMERIC
Local _nRegRejeita  := 0                                                As NUMERIC
Local _nPos                                                             As NUMERIC

Local _dDataLib     := CtoD(Space(08))                                  As DATE

//1="Aguardando Aprovação";2="Em Aprovação";3="Aguardando NFS";4="Aguardando Devolução";5="Devolvido";6="Em Atraso";7-"Rejeitado";8="Cancelado"
Begin Sequence
    SCR->(dbSetOrder(1))
    If !SCR->(MsSeek(FwXFilial("SCR")+_cTipoSCR+_cDoc))
        If _nOper == 5  //quando for extorno não existira o SCR posso retornar .T.
            _lRet := .T.
            _lZZR := .F. //indica que não localizou Remessa não ha como gravar observações
        Endif
        Break
    Endif
    //se não localizar e ou estiver com o Status Cancelado não prossegue
    ZZR->(dbSetOrder(1))
    If !ZZR->(DbSeek(FwXFilial("ZZR")+_cDoc))
        Aadd(_aObs, "Não localizou documento "+_cDoc+", tentando realizar controle de Alçada Ponto de Entrada [MTALCFIM]" )
        _lZZR := .F. //indica que não localizou Remessa não ha como gravar observações
        Break
    ElseIf ZZR->ZZR_STATUS == "8"
        Aadd(_aObs, "Documento "+_cDoc+", Cancelado, tentando realizar controle de Alçada Ponto de Entrada [MTALCFIM]" )
        Break
    Endif

    // Configuracao padrao MATA097 Aprovacao de Compras:
    // Para o tipo de WF == "PC"
    // CR_STATUS== "01" Bloqueado p/ sistema (aguardando outros niveis)
    // CR_STATUS== "02" Aguardando Liberacao do usuario
    // CR_STATUS== "03" Pedido Liberado pelo usuario
    // CR_STATUS== "06" Pedido Bloqueado pelo usuario
    // CR_STATUS== "05" Pedido Liberado por outro usuario
    //3 rejeitar
    //5 bloquear
    //6-Estornar

    _aStatus  := {}
    Aadd(_aStatus,{"",""})             //Bloqueado
    Aadd(_aStatus,{"1","Rejeitado"})    //Bloqueado
    Aadd(_aStatus,{"2","Aguardado Aprovacao"})
    Aadd(_aStatus,{"3","Aprovado"})
    Aadd(_aStatus,{"7","Reprovado"})
    Aadd(_aStatus,{"8","Aprov por Outro Usuario"})

    _cStatus := ""
    While SCR->(!Eof()) .And. FWxFilial("SCR")+_cTipoSCR+_cDoc == AllTrim(SCR->(CR_FILIAL+CR_TIPO+CR_NUM))
        If _lFirstNiv
            _cAuxNivel := SCR->CR_NIVEL
            _lFirstNiv := .F.
		EndIf
        _cStatus        := ""
        Do Case
            Case SCR->CR_STATUS == "03"
                //Validar quando for estorno pois não estara aprovado
                _cStatus        := If(_nOper==5,"2","3")

            Case SCR->CR_STATUS == "01" .AND. SCR->CR_NIVEL == _cAuxNivel
                RecLock('SCR',.F.)
                SCR->CR_STATUS  := "05"
                SCR->(MsUnlock())
                _cStatus        := "2"              //Em Aprovação
            /*
            Case SCR->CR_NIVEL == _cAuxNivel
                RecLock('SCR',.F.)
                SCR->CR_STATUS := "05"
                SCR->(MsUnlock())
                _cStatus        := "3"              //Aprovado Aguardando NFS
            */

            Case SCR->CR_STATUS == "01"
                If _lFirstNiv2
                    _cAuxNivel  := SCR->CR_NIVEL
                    _lFirstNiv2 := .F.
                EndIf
                RecLock('SCR',.F.)
                SCR->CR_STATUS  := IIF(SCR->CR_NIVEL == _cAuxNivel  ,"02","01")
                SCR->(MsUnlock())
                _cStatus        := IIF(SCR->CR_NIVEL == _cAuxNivel  ,"2","3")               //Em Aprovação  / Aprovado
            //Documento Bloqueado pelo usuario
            Case SCR->CR_STATUS == "04"   //_nOper 6
                Aadd(_aObs,"BLOQUEADO PELO APROVADOR "+SCR->CR_USER+" EM "+DtoC(SCR->CR_DATALIB)+" "+SubsTr(Time(),1,5) )
                _cStatus        := "2"              //Em Aprovação
            Case SCR->CR_STATUS == "05"
                If _lFirstNiv2
                    _cAuxNivel  := SCR->CR_NIVEL
                    _lFirstNiv2 := .F.
                EndIf
                _cStatus := IIF(SCR->CR_NIVEL == _cAuxNivel  ,"2","3")

            Case SCR->CR_STATUS == "06"
                _cStatus        := "7"              //Rejeitado
                _nRegRejeita    := SCR->(RecNo())
                Aadd(_aObs,"REJEITADO PELO APROVADOR "+SCR->CR_USER+" EM "+DtoC(SCR->CR_DATALIB)+" "+SubsTr(Time(),1,5))
            Case SCR->CR_STATUS == "02"
                _lScr := ZPesqNivel( _cDoc, _cTipoSCR, SCR->CR_NIVEL)
                If _lScr == .T.
                    RecLock('SCR',.F.)
                    SCR->CR_STATUS	:= "05"
                    SCR->(MsUnlock())
                    _cStatus        := "3"              //Aprovado Aguardando NFS
                Else
                    RecLock('SCR',.F.)
                    SCR->CR_STATUS	:= "02"
                    SCR->(MsUnlock())
                    _cStatus        := "2"              //Em Aprovação
                Endif
        EndCase
        If !Empty(SCR->CR_DATALIB)
            _dDataLib := SCR->CR_DATALIB
            //Aadd(_aObs, "Finalizado processo de Alcadas de Aprovacao " )
            Aadd(_aObs, "APROVADO COM SUCESSO " )
        Else
            _lPendente := .T.
        Endif
        //Caso esteja Rejeitado  Abortar
        If _cStatus == "7"
            Exit
        Endif
        SCR->( dbSkip() )
    EndDo
    _nPos := Ascan( _aStatus,{|x| AllTrim(x[1]) == AllTrim(_cStatus)})
    _cStatusZZR     := _aStatus[ _nPos,1 ] //Somo mais um para não dar erro se estiver zerado
    _cDescStatus    := _aStatus[ _nPos,2 ] //Somo mais um para não dar erro se estiver zerado
    //Aadd(_aObs, "Status Atual "+_cStatusZZR+"-"+_cDescStatus+" Controle de Alçada" )
    //Aadd(_aObs, "APROVADO COM SUCESSO " )


    Reclock("ZZR",.F.)
    If !Empty(_dDataLib) .Or. _cStatus == "7"  //_nOper = 7
	    ZZR->ZZR_DTAPRV		:= Date()
	    ZZR->ZZR_HRAPRV		:= SubsTr(Time(),1,5)
        If ZZR->(FieldPos("ZZR_USUALT")) > 0
		    ZZR->ZZR_USUALT	    := RetCodUsr()
		    ZZR->ZZR_DTALT 	    := Date()
		    ZZR->ZZR_HSALT	    := SubsTr(Time(),1,5)
        Endif
        If !_lPendente   //_cStatus <> "7" //Não existe masi nivel
            If _cStatus <> "7"
                ZZR->ZZR_DTLIB  := Date()   //Atualizar data AProvação ou rejeição
                ZZR->ZZR_HRLIB  := SubsTr(Time(),1,5)    //Atualizar data AProvação ou rejeição
            Endif
            ZZR->ZZR_STATUS := _cStatusZZR
        Endif
    Endif
    ZZR->(MsUnlock())

	If _cStatus == "7"
		_cMotivo := U_ZMTALCFMotivo( @_aObs )
        If _nRegRejeita > 0
            _nRegSCR    := SCR->(RecNo()) //não perder o ponteiro
            SCR->(DbGoto(_nRegRejeita))
            RecLock('SCR',.F.)
            SCR->CR_OBS	:= Upper(_cMotivo)+ CRLF + CRLF +AllTrim(SCR->CR_OBS)
            SCR->(MsUnlock())
            SCR->(DbGoto(_nRegSCR))
        Endif
	Endif

    //Verifica se precisa enviar e-mail para solicitante
    //If _lPendente .And. _cStatus <> "7"
        U_ZFAT31ES(_cTipoSCR, ZZR->ZZR_NUM, ZZR->ZZR_PRODUT, /*_cAssunto*/, ZZR->(Recno()),!_lPendente, If(_cStatus=="7",.T.,.F.))
    //Endif
    _lRet := .T.
End Sequence
//Caso tenha observações para serem gravadas
If Len(_aObs) > 0
    For _nPos := 1 To Len(_aObs)
        _cMens := Upper(_aObs[_nPos]) + CRLF
    Next
    If _lZZR //se localizou a remessa
        //Gravar OBSMOV
        U_ZFT31GRVO( _cMens)   //ZFAT31B
    Endif
    FWAlertWarning(_cMens, "MTALCFIM")
Endif

FWRestArea(_aAreaSCR)
FWRestArea(_aAreaZZR)
Return _lRet


/*/{Protheus.doc} ZPesqNivel
Consulta se existe SCR com o mesmo nível com Status 03
@type function
@author 	DAC- Denilso
@since 		14/07/2025
@version 	1.0
/*/
Static Function ZPesqNivel( _cNumDoc, _cTipoSCR, _cNivel )
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cWhere       := ""                                                   As CHARACTER
Local _lRet         := .F.                                                  As LOGICAL

Default _cNivel     := ""
    If !Empty(_cNivel)
        _cWhere := " AND SCR.CR_NIVEL    ='"+_cNivel+"' "
    Endif
	_cWhere := "%"+_cWhere+"%"

	BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT 	ISNULL( SCR.R_E_C_N_O_, 0)  AS  NREGSCR
		FROM  	%Table:SCR% SCR
		WHERE 	SCR.%notDel%
			AND SCR.CR_FILIAL 	= %xFilial:SCR%
			AND SCR.CR_NUM		= %Exp:_cNumDoc%
			AND SCR.CR_TIPO		= %Exp:_cTipoSCR%
            AND SCR.CR_STATUS   = '03'
			%Exp:_cWhere%
	EndSql
    If (_cAliasPesq)->(!EOF()) .And. (_cAliasPesq)->NREGSCR > 0
        _lRet := .T.
    Endif

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif

Return _lRet



/*/{Protheus.doc} ZFNumZZR
Tela para informar o motivo de Rejeição.@type function
@author 	DAC- Denilso
@since 		12/07/2025
@version 	1.0
@obs
/*/
Function U_ZMTALCFMotivo(_aObs)
Local _cMotivo := Space(150)                                    As CHARACTER
Local _llBtOk  := .F.                                           As LOGICAL
Local _oDlg	                                                    As OBJECT
Local _olMot	                                                As OBJECT

    DEFINE MSDIALOG _oDlg FROM 150, 180 To 285, 700 TITLE "Motivo de Rejeição "PIXEL
    @ 010,007 Say "Motivo :" OF _oDlg PIXEL
    @ 020,007 MSGET _olMot VAR _cMotivo PICTURE "@!" SIZE 250,11 	PIXEL

    DEFINE SBUTTON FROM 050, 200 TYPE 1 ENABLE ACTION {|| If(Empty(_cMotivo), MsgStop("O campo 'Motivo' é obrigatório para rejeitar Remessa!"), _oDlg:End()) } OF _oDlg
    DEFINE SBUTTON FROM 050, 230 TYPE 2 ENABLE ACTION {|| _llBtOk := FWAlertNoYes("Deseja Sair sem informar a Rejeicao, referente Remessa", "Atencao"),If(_llBtOk == .T., _oDlg:End(),) } OF _oDlg
    Activate Dialog _oDlg Centered

    //_cRet := "Motivo da Rejeição por parte do Aprovador : "
    _cRet := "REJEITADO COM SUCESSO"  + CRLF + CRLF
    _cRet += "MOTIVO : "
    If Empty(_cMotivo)
        _cRet       += " APROVADOR OPTOU POR NÃO COLOCAR MOTIVO"
        _cMotivo    += " APROVADOR OPTOU POR NÃO COLOCAR MOTIVO"
    Else
        _cRet += Upper(AllTrim(_cMotivo))
    Endif
    //msg tela
    Aadd(_aObs, _cRet )
    //msg banco
    _cMotivo := "REJEITADO COM SUCESSO MOTIVO "+ Upper(AllTrim(_cMotivo))
Return (_cMotivo)


