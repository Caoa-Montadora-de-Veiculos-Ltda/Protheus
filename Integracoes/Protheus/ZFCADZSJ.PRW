#Include "fw-tlpp-object.th"
#INCLUDE "PROTHEUS.CH"
#include "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"

//namespace caoa.custom.json

/*/{Protheus.doc} ZFCADZSJ
Função principal (Ponto de entrada)
/*/
User Function ZFCADZSJ() 
Local _oBrowse                              As Object
    // Seta a função com o novo nome
    SetFunName("ZFCADZSJ")
 	_oBrowse := FWMBrowse():New()
    _oBrowse:SetMenuDef("ZFCADZSJ")
    _oBrowse:SetAlias("ZJS")
    _oBrowse:SetDescription('Cadastro de Relacionamento JSON x SX3')
    _oBrowse:Activate()
    _oBrowse:DeActivate()
    _oBrowse:Destroy()
    FreeObj(_oBrowse)
Return .T.

/*/{Protheus.doc} MenuDef
Retorna o menu da rotina - Mantida como User Function para o AppMap expor ao framework
/*/
Static Function MenuDef() 
Local _aRotina := {} as Array
    Add Option _aRotina Title "Incluir"    Action "U_ZJSIncRef"                 Operation 3 Access 0 
    Add Option _aRotina Title 'Visualizar' Action 'VIEWDEF'                     Operation 2 Access 0
    Add Option _aRotina Title 'Alterar'    Action 'VIEWDEF'                     Operation 4 Access 0
    Add Option _aRotina Title 'Excluir'    Action 'VIEWDEF'                     Operation 5 Access 0
Return _aRotina


/*/{Protheus.doc} ModelDef
Definição do modelo de dados
/*/
Static Function ModelDef() as Object
Local _oModel      as Object
Local _oStruct     := FWFormStruct(1, 'ZJS')                    As Object
Local _bVldPre     := { || fValidPre() }                        As CodeBlock
Local _bVldPos     := { || fValidOK() }                         As CodeBlock
Local _bVldCommit  := { || fValidCommit() }                     As CodeBlock
Local _bVldCan     := { || fFechaTela() }                       As CodeBlock 
    _oModel := MPFormModel():New('Relacionamento JSON', _bVldPre, _bVldPos, _bVldCommit, _bVldCan) 
    _oModel:AddFields('ZJS_MASTER', Nil, _oStruct)
    _oModel:SetDescription('Modelo de Dados - Relacionamento JSON')
    _oModel:GetModel('ZJS_MASTER'):SetDescription('Relacionamento JSON')
    
    _oModel:SetPrimaryKey({'ZJS_FILIAL', 'ZJS_CODIGO', 'ZJS_REFER', 'ZJS_CPOSX3'})
    _oStruct:SetProperty('ZJS_CODIGO', MODEL_FIELD_INIT, {|| fNextNum()})
Return _oModel

/*/{Protheus.doc} ViewDef
Definição da interface visual
/*/
Static Function ViewDef() as Object
Local oView     := FWFormView():New()                           As Object
Local _oModel 		:= ModelDef()								As Object
Local _oStruct  := FWFormStruct(2, 'ZJS')                       As Object
    
    oView:SetModel(_oModel)
    oView:AddField('VIEW_ZJS', _oStruct, 'ZJS_MASTER')
    oView:CreateHorizontalBox('TELA', 100)
    oView:SetOwnerView('VIEW_ZJS', 'TELA')
Return oView


/*/{Protheus.doc} ZJSIncRef
Função de inclusão customizada via caixa de diálogo
/*/
User Function ZJSIncRef() as Logical // CORREÇÃO: Recebe o oModel direto
Local _aSays	    := {}                                                   As Array
Local _aButtons	    := {}                                                   As Array       
Local _cTitle  	    := OemToAnsi("Inclusão de relacionamento para Json")    As Character
Local _aParam  	    := {}                                                   As Array
Local _aRet    	    := {}                                                   As Array
Local _cCodRef	    := Space(TamSx3("ZJS_REFER")[1])                        As Character
Local _nRet			:= 0                                                    As Numeric
Local _nOpcao		                                                        As Numeric
Local _oSay                                                                 As Object  
Local _cTexto                                                               As Character
Local _cMens                                                                As Character                                             

Begin Sequence
    _nOpcao := 3
	aAdd(_aParam,{1,OemToAnsi("Codigo Referencia  : ") ,_cCodRef			,"@!"		,".T."	,"SX21" 	,".T."	,100,.F.}) 

	// Monta Tela principal
	// Monta Tela principal
    _cTexto  := "Informe no parametro o código de referência que deseja relacionar os campos da tabela Dicionario."
    aAdd( _aSays,OemToAnsi( _cTexto ) ) 
	//aAdd(_aSays,OemToAnsi("e o Dicionario Protheus, para ser utilizado em API's REST.."			)	) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aParam,_cTitle,@_aRet,,,.T.,,,,"ZJSINCREF",.T.,.F.)	}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.

	// Exibe tela de parametros
	FormBatch( _cTitle, _aSays, _aButtons )

	If _nRet <> 1
		Break
	Endif
	If Len(_aRet) == 0
        _cMens := "Necessário informar os parâmetros"
		FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
		Break 
	Endif
	FwMsgRun(,{ |_oSay| ZJSMrkRef(_aRet[1],  _nOpcao, @_oSay ) }, "Ajuste armazém de Recebimento ZD1", "Aguarde...")  //Separação Orçamentos / Aguarde
End Sequence
Return .T.


Static Function ZJSMrkRef( _cTabela, _nOpcao, _oSay )  As Logical
Local _oModel 	:= ModelDef()									            As OBJECT		
Local _cMens                                                    As Character           

Default _cTabela := ""
Default _nOpcao := 0

    SX2->(DbSetOrder(1))  //"X2_CHAVE" 
    If ! SX2->(DbSeek( _cTabela ))
        _cMens := "Nenhum campo encontrado no Dicionario Tabela: " + _cTabela
		FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  //deixar help padrão
        Return .F.
    Endif
    //_oModel := FWModelActive()
    // Ativa o modelo em modo de Inclusão se ele já não estiver ativo
    if _oModel != nil .and. !_oModel:IsActive()
        _oModel:SetOperation(_nOpcao)
        _oModel:Activate()
    Endif
    ZJSProcessMark( _oModel, _cTabela )
Return .T.


Static Function ZJSProcessMark(oModel, _cTabela) as Logical
Local _cCodigo                                              As Character
Local _nOperation                                           As Numeric
Local _oMark                                                As Object
Local _cAliasTmp                                            As Character
Local _lRet         := .F.                                  As Logical   

Default _cTabela    := ""

Begin Sequence
    _nOperation := oModel:GetOperation()
    _oMark      := FWMarkBrowse():New()
    _cAliasTmp  := "X3_TMP"
    If _nOperation <> 3
        _cCodigo    := oModel:GetValue("ZJS_MASTER", "ZJS_CODIGO")
        _cTabela    := oModel:GetValue("ZJS_MASTER", "ZJS_REFER")
    Else 
        _cCodigo    := fNextNum()  //carregar depois com atualização procimo registro
    Endif 

    If Empty(_cTabela)
        _cMens := "Não informada a referencia (Tabela)."
		FWAlertWarning(OemToAnsi(_cMens), "ATENCAO")  
        Break
    Endif

    // Query SQL que cruza o dicionário SX3 marcando o que já existe na ZJS para o par Código + Referência
    BeginSQL Alias _cAliasTmp
        SELECT 
            CASE WHEN ZJS.ZJS_CPOSX3 IS NOT NULL THEN 'X' ELSE ' ' END AS OK, 
            SX3.X3_CAMPO, 
            SX3.X3_TIPO, 
            SX3.X3_TITULO 
        FROM 
            %Table:SX3% SX3
        LEFT JOIN 
            %Table:ZJS% ZJS ON ZJS.ZJS_CODIGO   = %Exp:_cCodigo% 
                           AND ZJS.ZJS_REFER    = %Exp:_cTabela% 
                           AND ZJS.ZJS_CPOSX3   = SX3.X3_CAMPO
                           AND ZJS.%notDel%
        WHERE 
            SX3.X3_ARQUIVO = %Exp:_cTabela%
            AND SX3.%notDel%
    EndSQL
    
    if (_cAliasTmp)->(Eof())
        Help("", 1, "ZJS_NOTABLE", Nil, "Nenhum campo encontrado no SX3 para a tabela: " + _cTabela, 1, 0)
        (_cAliasTmp)->(DBCloseArea())
        return .F.
    endif
    
    _oMark:SetAlias(_cAliasTmp)
    _oMark:SetMarkColumns("OK")
    _oMark:SetDescription("Campos Disponíveis no SX3 para " + _cTabela)
    
    _oMark:AddColumn({ "Campo",    {|| (cAliasTmp)->X3_CAMPO  }, "C", 10, 0, "@!" })
    _oMark:AddColumn({ "Título",   {|| (cAliasTmp)->X3_TITULO }, "C", 30, 0, "@!" })
    _oMark:AddColumn({ "Tipo",     {|| (cAliasTmp)->X3_TIPO   }, "C", 10, 0, "@!" })
    
    _oMark:Activate()
    
    // Se a operação for apenas Visualizar, encerra sem alterar banco de dados
    if _nOperation == 2
        (_cAliasTmp)->(DBCloseArea())
        return .T.
    endif
    
    // Processamento das marcações diretamente na tabela ZJS
    dbSelectArea("ZJS")
    ZJS->(dbSetOrder(1)) 
    (_cAliasTmp)->(DBGoTop())
    
    while ! (_cAliasTmp)->(Eof())
        if _oMark:IsMark()
            // Se marcou e não existia, INCLUI a linha na ZJS vinculando o código e a referência
            if ! ZJS->(dbSeek(xFilial("ZJS") + _cCodigo + _cTabela)) .or. AllTrim(ZJS->ZJS_CPOSX3) != AllTrim((_cAliasTmp)->X3_CAMPO)
                RecLock("ZJS", .T.)
                    ZJS->ZJS_FILIAL := xFilial("ZJS")
                    ZJS->ZJS_CODIGO := _cCodigo
                    ZJS->ZJS_REFER  := _cTabela
                    ZJS->ZJS_CPOSX3 := (_cAliasTmp)->X3_CAMPO
                    ZJS->ZJS_CPOJSO := Lower((_cAliasTmp)->X3_CAMPO) 
                    ZJS->ZJS_ATIVO  := "1" 
                    ZJS->ZJS_OBRIG  := "2" 
                    ZJS->ZJS_DTCAD  := Date()
                    ZJS->ZJS_USUCAD := RetCodUsr()
                ZJS->(MsUnLock())
            endif
        else
            // Se desmarcou e a linha existia na ZJS, EXCLUI ela
            if ZJS->(dbSeek(xFilial("ZJS") + _cCodigo + _cTabela))
                while !ZJS->(Eof()) .and. ZJS->ZJS_CODIGO == _cCodigo .and. ZJS->ZJS_REFER == _cTabela
                    if AllTrim(ZJS->ZJS_CPOSX3) == AllTrim((_cAliasTmp)->X3_CAMPO)
                        RecLock("ZJS", .F.)
                            ZJS->(dbDelete())
                        ZJS->(MsUnLock())
                        exit
                    endif
                    ZJS->(DBSkip())
                enddo
            endif
        endif
        (_cAliasTmp)->(DBSkip())
    Enddo
    (_cAliasTmp)->(DBCloseArea())
    _lRet := .T.
End Sequence    
Return _lRet


Static Function fNextNum() as Character
Local _cNextNum as Character
    Select NextValue for ZJS_CODIGO from ZJS where ZJS_FILIAL = xFilial() into _cNextNum
    Return _cNextNum
